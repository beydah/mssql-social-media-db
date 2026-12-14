-- 016_views_and_atomic_procedures.sql
-- Adds five read-optimized views and five transactional stored procedures for
-- keyset feed pagination, atomic engagement counter maintenance, direct
-- messaging, and soft-delete workflows.
-- Idempotent: uses CREATE OR ALTER for every view and procedure.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- =========================================================================
-- Views
-- =========================================================================

CREATE OR ALTER VIEW dbo.vw_Active_Feed
AS
SELECT
    c.ID AS Content_ID,
    c.User_ID AS Author_User_ID,
    u.Username AS Author_Username,
    u.Profile_Picture_URL AS Author_Avatar_URL,
    c.Title,
    c.Description,
    c.Type,
    c.Content_URL,
    c.Hashtags,
    c.View_Count,
    c.Like_Count,
    c.Comment_Count,
    c.Creation_Date,
    c.Updated_At
FROM dbo.Content AS c
JOIN dbo.Customer AS u
    ON u.ID = c.User_ID
WHERE c.Deleted_At IS NULL
  AND u.Deleted_At IS NULL
  AND u.Account_Status = 1;
GO

CREATE OR ALTER VIEW dbo.vw_User_Profile_Summary
AS
SELECT
    u.ID AS User_ID,
    u.Username,
    u.Name,
    u.Surname,
    u.Profile_Picture_URL,
    u.Biography,
    u.Follower_Count,
    u.Following_Count,
    u.Content_Count,
    u.Private_Account,
    u.Account_Status,
    u.Registration_Date,
    u.Last_Login_Date,
    l.Country,
    l.City,
    lang.Name AS Preferred_Language
FROM dbo.Customer AS u
LEFT JOIN dbo.Location AS l
    ON l.ID = u.Location_ID
LEFT JOIN dbo.Settings AS s
    ON s.User_ID = u.ID
LEFT JOIN dbo.Language AS lang
    ON lang.ID = s.Selected_Language_ID
WHERE u.Deleted_At IS NULL;
GO

CREATE OR ALTER VIEW dbo.vw_Trending_Hashtags
AS
SELECT
    h.ID AS Hashtag_ID,
    h.Name AS Hashtag,
    hc.Name AS Category_Name,
    hc.isLimited,
    hc.Limit_Age,
    h.Usage_Count,
    h.Popularity_Score
FROM dbo.Hashtag AS h
LEFT JOIN dbo.Hashtag_Category AS hc
    ON hc.ID = h.Hashtag_Category_ID;
GO

CREATE OR ALTER VIEW dbo.vw_Moderation_Queue
AS
SELECT
    r.ID AS Report_ID,
    rt.Category_Name,
    rt.Name AS Report_Reason,
    rt.Importance_Score,
    rt.Deadline_Duration,
    r.Reporter_User_ID,
    rep.Username AS Reporter_Username,
    r.Related_User_ID,
    r.Related_Content_ID,
    r.Related_Comment_ID,
    r.Related_Message_ID,
    r.Same_Report_Num,
    r.Description,
    r.Creation_Date
FROM dbo.Report AS r
JOIN dbo.Report_Type AS rt
    ON rt.ID = r.Report_Type_ID
JOIN dbo.Customer AS rep
    ON rep.ID = r.Reporter_User_ID
WHERE r.Status = 0;
GO

CREATE OR ALTER VIEW dbo.vw_Unread_Notifications
AS
SELECT
    n.ID AS Notification_ID,
    n.User_ID AS Recipient_User_ID,
    n.Related_User_ID AS Actor_User_ID,
    actor.Username AS Actor_Username,
    n.Content_Type,
    n.Related_Content_ID,
    n.Related_Message_ID,
    n.Related_Link,
    n.Notification_Date
FROM dbo.Notification AS n
LEFT JOIN dbo.Customer AS actor
    ON actor.ID = n.Related_User_ID
WHERE ISNULL(n.Read_Status, 0) = 0;
GO

-- =========================================================================
-- Stored Procedures
-- =========================================================================

CREATE OR ALTER PROCEDURE dbo.sp_Get_Home_Feed
    @Viewer_User_ID INT,
    @Page_Size INT = 20,
    @Before_Content_ID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Page_Size IS NULL OR @Page_Size < 1
        SET @Page_Size = 20;
    IF @Page_Size > 100
        SET @Page_Size = 100;

    SELECT TOP (@Page_Size)
        f.Content_ID,
        f.Author_User_ID,
        f.Author_Username,
        f.Author_Avatar_URL,
        f.Title,
        f.Description,
        f.Type,
        f.Content_URL,
        f.Hashtags,
        f.View_Count,
        f.Like_Count,
        f.Comment_Count,
        f.Creation_Date
    FROM dbo.vw_Active_Feed AS f
    WHERE (
            f.Author_User_ID = @Viewer_User_ID
            OR EXISTS (
                SELECT 1
                FROM dbo.Follow AS fl
                WHERE fl.Follower_User_ID = @Viewer_User_ID
                  AND fl.Following_User_ID = f.Author_User_ID
                  AND fl.Follow_Status = 1
            )
          )
      AND NOT EXISTS (
            SELECT 1
            FROM dbo.Blocking AS b
            WHERE (b.Blocking_User_ID = @Viewer_User_ID AND b.Blocked_User_ID = f.Author_User_ID)
               OR (b.Blocking_User_ID = f.Author_User_ID AND b.Blocked_User_ID = @Viewer_User_ID)
          )
      AND (@Before_Content_ID IS NULL OR f.Content_ID < @Before_Content_ID)
    ORDER BY f.Content_ID DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Toggle_Like
    @User_ID INT,
    @Content_ID INT,
    @Is_Liked BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Author_ID INT;
    DECLARE @Content_Type VARCHAR(100);

    SELECT
        @Author_ID = User_ID,
        @Content_Type = Type
    FROM dbo.Content
    WHERE ID = @Content_ID
      AND Deleted_At IS NULL;

    IF @Author_ID IS NULL
        THROW 50101, 'Content not found or already deleted.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF EXISTS (
            SELECT 1
            FROM dbo.Liked WITH (UPDLOCK, HOLDLOCK)
            WHERE User_ID = @User_ID
              AND Liked_Content_ID = @Content_ID
        )
        BEGIN
            DELETE FROM dbo.Liked
            WHERE User_ID = @User_ID
              AND Liked_Content_ID = @Content_ID;

            UPDATE dbo.Content
            SET Like_Count = CASE WHEN Like_Count > 0 THEN Like_Count - 1 ELSE 0 END,
                Updated_At = SYSUTCDATETIME()
            WHERE ID = @Content_ID;

            SET @Is_Liked = 0;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.Liked
                (User_ID, Liked_User_ID, Liked_Content_ID, Content_Type, Time_Spent)
            VALUES
                (@User_ID, @Author_ID, @Content_ID, @Content_Type, '00:00:00');

            UPDATE dbo.Content
            SET Like_Count = Like_Count + 1,
                Updated_At = SYSUTCDATETIME()
            WHERE ID = @Content_ID;

            SET @Is_Liked = 1;
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Toggle_Follow
    @Follower_User_ID INT,
    @Following_User_ID INT,
    @Is_Following BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Follower_User_ID = @Following_User_ID
        THROW 50100, 'A user cannot follow themselves.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF EXISTS (
            SELECT 1
            FROM dbo.Follow WITH (UPDLOCK, HOLDLOCK)
            WHERE Follower_User_ID = @Follower_User_ID
              AND Following_User_ID = @Following_User_ID
        )
        BEGIN
            DELETE FROM dbo.Follow
            WHERE Follower_User_ID = @Follower_User_ID
              AND Following_User_ID = @Following_User_ID;

            UPDATE dbo.Customer
            SET Following_Count = CASE WHEN Following_Count > 0 THEN Following_Count - 1 ELSE 0 END,
                Updated_At = SYSUTCDATETIME()
            WHERE ID = @Follower_User_ID;

            UPDATE dbo.Customer
            SET Follower_Count = CASE WHEN Follower_Count > 0 THEN Follower_Count - 1 ELSE 0 END,
                Updated_At = SYSUTCDATETIME()
            WHERE ID = @Following_User_ID;

            SET @Is_Following = 0;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.Follow (Follower_User_ID, Following_User_ID, Follow_Status)
            VALUES (@Follower_User_ID, @Following_User_ID, 1);

            UPDATE dbo.Customer
            SET Following_Count = Following_Count + 1,
                Updated_At = SYSUTCDATETIME()
            WHERE ID = @Follower_User_ID;

            UPDATE dbo.Customer
            SET Follower_Count = Follower_Count + 1,
                Updated_At = SYSUTCDATETIME()
            WHERE ID = @Following_User_ID;

            SET @Is_Following = 1;
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Send_Direct_Message
    @Sender_User_ID INT,
    @Recipient_User_ID INT,
    @Type VARCHAR(100) = 'txt',
    @Content_URL VARCHAR(500) = NULL,
    @Conversation_ID INT OUTPUT,
    @Message_ID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Sender_User_ID = @Recipient_User_ID
        THROW 50102, 'Cannot send a direct message to yourself.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @Conversation_ID = ID
        FROM dbo.Conversation WITH (UPDLOCK, HOLDLOCK)
        WHERE (North_User_ID = @Sender_User_ID AND South_User_ID = @Recipient_User_ID)
           OR (North_User_ID = @Recipient_User_ID AND South_User_ID = @Sender_User_ID);

        IF @Conversation_ID IS NULL
        BEGIN
            INSERT INTO dbo.Message
                (Conversation_ID, Sender_User_ID, Recipient_User_ID, Type, Content_URL, Message_Status)
            VALUES
                (NULL, @Sender_User_ID, @Recipient_User_ID, @Type, @Content_URL, 1);

            SET @Message_ID = SCOPE_IDENTITY();

            INSERT INTO dbo.Conversation
                (North_User_ID, South_User_ID, Last_Message_ID, Last_Message_Sender_User_ID,
                 Last_Message_Content_Type, North_User_isRead, South_User_isRead, Last_Message_Date)
            VALUES
                (@Sender_User_ID, @Recipient_User_ID, @Message_ID, @Sender_User_ID,
                 @Type, 1, 0, GETDATE());

            SET @Conversation_ID = SCOPE_IDENTITY();

            UPDATE dbo.Message
            SET Conversation_ID = @Conversation_ID
            WHERE ID = @Message_ID;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.Message
                (Conversation_ID, Sender_User_ID, Recipient_User_ID, Type, Content_URL, Message_Status)
            VALUES
                (@Conversation_ID, @Sender_User_ID, @Recipient_User_ID, @Type, @Content_URL, 1);

            SET @Message_ID = SCOPE_IDENTITY();

            UPDATE dbo.Conversation
            SET Last_Message_ID = @Message_ID,
                Last_Message_Sender_User_ID = @Sender_User_ID,
                Last_Message_Content_Type = @Type,
                North_User_isRead = CASE WHEN North_User_ID = @Sender_User_ID THEN 1 ELSE 0 END,
                South_User_isRead = CASE WHEN South_User_ID = @Sender_User_ID THEN 1 ELSE 0 END,
                Last_Message_Date = GETDATE()
            WHERE ID = @Conversation_ID;
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Soft_Delete_Content
    @User_ID INT,
    @Content_ID INT,
    @Affected BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Affected = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.Content
        SET Deleted_At = SYSUTCDATETIME(),
            Updated_At = SYSUTCDATETIME()
        WHERE ID = @Content_ID
          AND User_ID = @User_ID
          AND Deleted_At IS NULL;

        IF @@ROWCOUNT = 1
        BEGIN
            UPDATE dbo.Customer
            SET Content_Count = CASE WHEN Content_Count > 0 THEN Content_Count - 1 ELSE 0 END,
                Updated_At = SYSUTCDATETIME()
            WHERE ID = @User_ID;

            SET @Affected = 1;
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
