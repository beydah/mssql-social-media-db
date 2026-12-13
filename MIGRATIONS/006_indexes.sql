-- 006_indexes.sql
-- Index optimization for the base schema.
-- The original schema only had clustered primary keys and unique constraints, so
-- foreign-key joins and the main feed/moderation queries fell back to scans.
-- Every index is created only when missing; the script is safe to re-run.
--
-- These indexes target a read-heavy social workload. Review them against your own
-- write volume and drop the ones you do not need.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- Content feed
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Content') AND name = N'IX_Content_User_Creation')
    CREATE INDEX IX_Content_User_Creation ON dbo.Content (User_ID, Creation_Date DESC) INCLUDE (Type, View_Count, Like_Count, Comment_Count);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Content') AND name = N'IX_Content_Creation')
    CREATE INDEX IX_Content_Creation ON dbo.Content (Creation_Date DESC) INCLUDE (User_ID, Type);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Content') AND name = N'IX_Content_Location')
    CREATE INDEX IX_Content_Location ON dbo.Content (Location_ID);
GO

-- Comments
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Comment') AND name = N'IX_Comment_Content_Date')
    CREATE INDEX IX_Comment_Content_Date ON dbo.Comment (Content_ID, Comment_Date) INCLUDE (User_ID, Like_Count);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Comment') AND name = N'IX_Comment_User')
    CREATE INDEX IX_Comment_User ON dbo.Comment (User_ID, Comment_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Comment') AND name = N'IX_Comment_Reply')
    CREATE INDEX IX_Comment_Reply ON dbo.Comment (Reply_Comment_ID);
GO

-- Likes
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Liked') AND name = N'IX_Liked_Content')
    CREATE INDEX IX_Liked_Content ON dbo.Liked (Liked_Content_ID) INCLUDE (User_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Liked') AND name = N'IX_Liked_User')
    CREATE INDEX IX_Liked_User ON dbo.Liked (User_ID, Like_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Liked') AND name = N'IX_Liked_Comment')
    CREATE INDEX IX_Liked_Comment ON dbo.Liked (Liked_Comment_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Liked') AND name = N'IX_Liked_LikedUser')
    CREATE INDEX IX_Liked_LikedUser ON dbo.Liked (Liked_User_ID);
GO

-- Social graph
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Follow') AND name = N'IX_Follow_Follower')
    CREATE INDEX IX_Follow_Follower ON dbo.Follow (Follower_User_ID, Follow_Start_Date DESC) INCLUDE (Following_User_ID, Follow_Status);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Follow') AND name = N'IX_Follow_Following')
    CREATE INDEX IX_Follow_Following ON dbo.Follow (Following_User_ID) INCLUDE (Follower_User_ID);
GO

-- Messaging
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Message') AND name = N'IX_Message_Conversation_Date')
    CREATE INDEX IX_Message_Conversation_Date ON dbo.Message (Conversation_ID, Creation_Date) INCLUDE (Sender_User_ID, Type, Message_Status);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Message') AND name = N'IX_Message_Sender')
    CREATE INDEX IX_Message_Sender ON dbo.Message (Sender_User_ID, Creation_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Message') AND name = N'IX_Message_Recipient')
    CREATE INDEX IX_Message_Recipient ON dbo.Message (Recipient_User_ID, Creation_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Message') AND name = N'IX_Message_Location')
    CREATE INDEX IX_Message_Location ON dbo.Message (Location_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Conversation') AND name = N'IX_Conversation_North')
    CREATE INDEX IX_Conversation_North ON dbo.Conversation (North_User_ID, Last_Message_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Conversation') AND name = N'IX_Conversation_South')
    CREATE INDEX IX_Conversation_South ON dbo.Conversation (South_User_ID, Last_Message_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Conversation') AND name = N'IX_Conversation_LastMessage')
    CREATE INDEX IX_Conversation_LastMessage ON dbo.Conversation (Last_Message_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Conversation') AND name = N'IX_Conversation_LastSender')
    CREATE INDEX IX_Conversation_LastSender ON dbo.Conversation (Last_Message_Sender_User_ID);
GO

-- Notifications
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Notification') AND name = N'IX_Notification_User_Read')
    CREATE INDEX IX_Notification_User_Read ON dbo.Notification (User_ID, Read_Status, Notification_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Notification') AND name = N'IX_Notification_Content')
    CREATE INDEX IX_Notification_Content ON dbo.Notification (Related_Content_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Notification') AND name = N'IX_Notification_Message')
    CREATE INDEX IX_Notification_Message ON dbo.Notification (Related_Message_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Notification') AND name = N'IX_Notification_RelatedUser')
    CREATE INDEX IX_Notification_RelatedUser ON dbo.Notification (Related_User_ID);
GO

-- Blocking
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Blocking') AND name = N'IX_Blocking_BlockingUser')
    CREATE INDEX IX_Blocking_BlockingUser ON dbo.Blocking (Blocking_User_ID, Blocking_Start_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Blocking') AND name = N'IX_Blocking_BlockedUser')
    CREATE INDEX IX_Blocking_BlockedUser ON dbo.Blocking (Blocked_User_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Blocking') AND name = N'IX_Blocking_Reason')
    CREATE INDEX IX_Blocking_Reason ON dbo.Blocking (Blocking_Reason_ID);
GO

-- Moderation
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_Status_Date')
    CREATE INDEX IX_Report_Status_Date ON dbo.Report (Status, Creation_Date DESC) INCLUDE (Report_Type_ID, Reporter_User_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_Reporter')
    CREATE INDEX IX_Report_Reporter ON dbo.Report (Reporter_User_ID, Creation_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_Type')
    CREATE INDEX IX_Report_Type ON dbo.Report (Report_Type_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_RelatedContent')
    CREATE INDEX IX_Report_RelatedContent ON dbo.Report (Related_Content_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_RelatedUser')
    CREATE INDEX IX_Report_RelatedUser ON dbo.Report (Related_User_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_RelatedMessage')
    CREATE INDEX IX_Report_RelatedMessage ON dbo.Report (Related_Message_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_RelatedComment')
    CREATE INDEX IX_Report_RelatedComment ON dbo.Report (Related_Comment_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Report') AND name = N'IX_Report_RelatedHashtag')
    CREATE INDEX IX_Report_RelatedHashtag ON dbo.Report (Related_Hashtag_ID);
GO

-- Advertising
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AD') AND name = N'IX_AD_Status_Dates')
    CREATE INDEX IX_AD_Status_Dates ON dbo.AD (AD_Status, Publish_Date, End_Date);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AD') AND name = N'IX_AD_TargetLocation')
    CREATE INDEX IX_AD_TargetLocation ON dbo.AD (Target_Location_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AD') AND name = N'IX_AD_TargetLanguage')
    CREATE INDEX IX_AD_TargetLanguage ON dbo.AD (Target_Language_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AD') AND name = N'IX_AD_TargetHashtagCategory')
    CREATE INDEX IX_AD_TargetHashtagCategory ON dbo.AD (Target_Hashtag_Category_ID);
GO

-- Audit and analytics
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.User_Logs') AND name = N'IX_User_Logs_User_Time')
    CREATE INDEX IX_User_Logs_User_Time ON dbo.User_Logs (User_ID, Event_Time DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.User_Logs') AND name = N'IX_User_Logs_Location')
    CREATE INDEX IX_User_Logs_Location ON dbo.User_Logs (Login_Location_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Analytics') AND name = N'IX_Analytics_User_Date')
    CREATE INDEX IX_Analytics_User_Date ON dbo.Analytics (User_ID, Analysis_Date DESC);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Analytics') AND name = N'IX_Analytics_MostContent')
    CREATE INDEX IX_Analytics_MostContent ON dbo.Analytics (Most_Pop_Content_ID);
GO

-- Sessions, requests and recommendations
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Cookies') AND name = N'IX_Cookies_User')
    CREATE INDEX IX_Cookies_User ON dbo.Cookies (User_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Request') AND name = N'IX_Request_Receiver')
    CREATE INDEX IX_Request_Receiver ON dbo.Request (Recevier_User_ID, Request_Status);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Request') AND name = N'IX_Request_Sender')
    CREATE INDEX IX_Request_Sender ON dbo.Request (Sender_User_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Recommendation_Content') AND name = N'IX_Recommendation_Content_User')
    CREATE INDEX IX_Recommendation_Content_User ON dbo.Recommendation_Content (User_ID, Status) INCLUDE (Recommendation_Content_ID, Algorithm_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Recommendation_Content') AND name = N'IX_Recommendation_Content_Algorithm')
    CREATE INDEX IX_Recommendation_Content_Algorithm ON dbo.Recommendation_Content (Algorithm_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Recommendation_Content') AND name = N'IX_Recommendation_Content_Target')
    CREATE INDEX IX_Recommendation_Content_Target ON dbo.Recommendation_Content (Recommendation_Content_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Recommendation_User') AND name = N'IX_Recommendation_User_User')
    CREATE INDEX IX_Recommendation_User_User ON dbo.Recommendation_User (User_ID, Status) INCLUDE (Recommendation_User_ID, Algorithm_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Recommendation_User') AND name = N'IX_Recommendation_User_Algorithm')
    CREATE INDEX IX_Recommendation_User_Algorithm ON dbo.Recommendation_User (Algorithm_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Recommendation_User') AND name = N'IX_Recommendation_User_Target')
    CREATE INDEX IX_Recommendation_User_Target ON dbo.Recommendation_User (Recommendation_User_ID);
GO

-- Small lookups and defaults
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Hashtag') AND name = N'IX_Hashtag_Category')
    CREATE INDEX IX_Hashtag_Category ON dbo.Hashtag (Hashtag_Category_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Algorithm') AND name = N'IX_Algorithm_User')
    CREATE INDEX IX_Algorithm_User ON dbo.Algorithm (User_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Customer') AND name = N'IX_Customer_Location')
    CREATE INDEX IX_Customer_Location ON dbo.Customer (Location_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Settings') AND name = N'IX_Settings_Language')
    CREATE INDEX IX_Settings_Language ON dbo.Settings (Selected_Language_ID);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Settings') AND name = N'IX_Settings_Location')
    CREATE INDEX IX_Settings_Location ON dbo.Settings (Selected_Location_ID);
GO
