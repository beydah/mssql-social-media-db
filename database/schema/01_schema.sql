-- Social Media Database - base schema
-- Tables, primary/unique keys, defaults, check constraints and foreign keys.
-- Source: AdvancedMedia_DB.bak (SQL Server 2022), scripted 2026-12-13.
-- Run inside an empty database; see 00_create_database.sql and README.md.
-- NOTE: sysdiagrams (SSMS diagram helper table) is intentionally excluded.

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[AD](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Title] [varchar](100) NOT NULL,
	[Description] [varchar](500) NOT NULL,
	[Content_Type] [varchar](100) NULL,
	[Content_URL] [varchar](500) NULL,
	[AD_Link] [varchar](500) NULL,
	[AD_Status] [bit] NOT NULL,
	[Target_Age_AVG] [tinyint] NOT NULL,
	[Target_Gender] [bit] NULL,
	[Target_Location_ID] [smallint] NULL,
	[Target_Language_ID] [tinyint] NULL,
	[Target_Hashtag_Category_ID] [tinyint] NULL,
	[Impressions] [int] NOT NULL,
	[View_Count] [int] NOT NULL,
	[Clikcs] [smallint] NOT NULL,
	[Conversions] [smallint] NOT NULL,
	[Budget] [money] NOT NULL,
	[Spend_Budget] [money] NOT NULL,
	[Payment_Status] [bit] NOT NULL,
	[Card_Number] [int] NULL,
	[Card_Expiration_Date] [date] NULL,
	[Card_Fullname] [varchar](100) NULL,
	[Card_CVC] [tinyint] NULL,
	[Publish_Date] [smalldatetime] NULL,
	[End_Date] [smalldatetime] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Algorithm](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Type] [varchar](100) NOT NULL,
	[Name] [varchar](100) NOT NULL,
	[Description] [varchar](500) NOT NULL,
	[Status] [bit] NOT NULL,
	[User_Satisfaction] [tinyint] NOT NULL,
	[Sensitivity] [tinyint] NOT NULL,
	[User_ID] [int] NOT NULL,
	[Creation_Date] [smalldatetime] NOT NULL,
	[Update_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Analytics](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Most_Pop_Content_ID] [int] NULL,
	[Daily_New_Follower_Num] [smallint] NOT NULL,
	[Dailty_Content_Num] [tinyint] NOT NULL,
	[Daily_Like_Num] [int] NOT NULL,
	[Daily_Comment_Num] [smallint] NOT NULL,
	[AD_Effectiveness] [tinyint] NOT NULL,
	[User_Loyality] [tinyint] NOT NULL,
	[Analysis_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Blocking](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Blocking_User_ID] [int] NOT NULL,
	[Blocked_User_ID] [int] NOT NULL,
	[Blocking_Reason_ID] [tinyint] NOT NULL,
	[Blocking_Start_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Blocking_Reason](
	[ID] [tinyint] IDENTITY(1,1) NOT NULL,
	[Category] [varchar](100) NOT NULL,
	[Name] [varchar](100) NOT NULL,
	[Description] [varchar](500) NOT NULL,
	[Usage_Frequency] [int] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Comment](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Content_ID] [int] NULL,
	[Reply_Comment_ID] [int] NULL,
	[Content_Hashtags] [varchar](500) NULL,
	[Like_Count] [int] NOT NULL,
	[Reply_Count] [int] NOT NULL,
	[Comment_Date] [smalldatetime] NOT NULL,
	[Update_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Content](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Title] [varchar](100) NULL,
	[Description] [varchar](500) NULL,
	[Type] [varchar](100) NOT NULL,
	[Content_URL] [varchar](500) NOT NULL,
	[Location_ID] [smallint] NULL,
	[Hashtags] [varchar](500) NULL,
	[Tagged_Users] [varchar](500) NULL,
	[View_Count] [int] NOT NULL,
	[Like_Count] [int] NOT NULL,
	[Comment_Count] [int] NOT NULL,
	[Reported_Count] [int] NOT NULL,
	[Creation_Date] [smalldatetime] NOT NULL,
	[Update_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Conversation](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[North_User_ID] [int] NOT NULL,
	[South_User_ID] [int] NOT NULL,
	[Last_Message_ID] [int] NOT NULL,
	[Last_Message_Sender_User_ID] [int] NOT NULL,
	[Last_Message_Content_Type] [varchar](100) NOT NULL,
	[North_User_isRead] [bit] NULL,
	[South_User_isRead] [bit] NULL,
	[isWatchlisted] [bit] NOT NULL,
	[Last_Message_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Cookies](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Created_By_Application] [varchar](100) NOT NULL,
	[Cookie_Type] [varchar](100) NOT NULL,
	[Purpose_Of] [varchar](100) NOT NULL,
	[Description] [varchar](500) NOT NULL,
	[Value] [varchar](500) NOT NULL,
	[Source_URL] [varchar](500) NOT NULL,
	[File_Location_On_Users_Device_URL] [varchar](500) NOT NULL,
	[Frequency_Of_Use] [tinyint] NOT NULL,
	[Security_Status] [bit] NULL,
	[Creation_Date] [smalldatetime] NOT NULL,
	[Last_Access_Date] [smalldatetime] NOT NULL,
	[Last_Update_Date] [smalldatetime] NOT NULL,
	[Expiration_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Customer](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Username] [varchar](100) NOT NULL,
	[Password] [varchar](100) NOT NULL,
	[Email] [varchar](100) NOT NULL,
	[Phone] [int] NOT NULL,
	[Name] [varchar](100) NULL,
	[Surname] [varchar](100) NULL,
	[Birthday] [smalldatetime] NULL,
	[Gender] [bit] NULL,
	[Profile_Picture_URL] [varchar](100) NULL,
	[Biography] [varchar](500) NULL,
	[Location_ID] [smallint] NULL,
	[Complaint_Count] [int] NOT NULL,
	[Follower_Count] [int] NOT NULL,
	[Following_Count] [int] NOT NULL,
	[Content_Count] [int] NOT NULL,
	[Private_Account] [bit] NOT NULL,
	[Account_Status] [bit] NOT NULL,
	[Registration_Date] [smalldatetime] NOT NULL,
	[Last_Login_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Follow](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Follower_User_ID] [int] NULL,
	[Following_User_ID] [int] NULL,
	[Follow_Status] [bit] NOT NULL,
	[Follow_Start_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Hashtag](
	[ID] [smallint] IDENTITY(1,1) NOT NULL,
	[Name] [varchar](100) NOT NULL,
	[Hashtag_Category_ID] [tinyint] NOT NULL,
	[Popularity_Score] [int] NOT NULL,
	[Usage_Count] [int] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Hashtag_Category](
	[ID] [tinyint] IDENTITY(1,1) NOT NULL,
	[Name] [varchar](100) NOT NULL,
	[Popularity_Score] [int] NOT NULL,
	[isLimited] [bit] NOT NULL,
	[Limit_Age] [tinyint] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Language](
	[ID] [tinyint] IDENTITY(1,1) NOT NULL,
	[Name] [varchar](100) NOT NULL,
	[Direction] [bit] NULL,
	[Population] [int] NULL,
	[Creation_Date] [smalldatetime] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Liked](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Liked_User_ID] [int] NULL,
	[Liked_Content_ID] [int] NULL,
	[Liked_Comment_ID] [int] NULL,
	[Hashtags] [varchar](500) NULL,
	[Content_Type] [varchar](100) NOT NULL,
	[Time_Spent] [time](7) NOT NULL,
	[Return_Frequency] [tinyint] NOT NULL,
	[Like_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Location](
	[ID] [smallint] IDENTITY(1,1) NOT NULL,
	[Continent] [varchar](100) NOT NULL,
	[Country] [varchar](100) NOT NULL,
	[City] [varchar](100) NULL,
	[GMT_Difference] [tinyint] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Message](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Conversation_ID] [int] NULL,
	[Sender_User_ID] [int] NULL,
	[Recipient_User_ID] [int] NOT NULL,
	[Type] [varchar](100) NOT NULL,
	[Content_URL] [varchar](500) NULL,
	[Location_ID] [smallint] NULL,
	[Message_Status] [bit] NULL,
	[isSpam] [bit] NOT NULL,
	[isBlocking] [bit] NOT NULL,
	[isDeleted] [bit] NOT NULL,
	[Related_Hashtag_ID] [smallint] NULL,
	[Creation_Date] [smalldatetime] NOT NULL,
	[Deletion_Date] [smalldatetime] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Notification](
	[ID] [smallint] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Content_Type] [varchar](100) NULL,
	[Shorted_Content_URL] [varchar](500) NULL,
	[Related_Content_ID] [int] NULL,
	[Related_User_ID] [int] NULL,
	[Related_Message_ID] [int] NULL,
	[Related_Link] [varchar](500) NULL,
	[Read_Status] [bit] NULL,
	[Notification_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Recommendation_Content](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Recommendation_Content_ID] [int] NOT NULL,
	[Algorithm_ID] [int] NOT NULL,
	[Status] [bit] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Recommendation_User](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Recommendation_User_ID] [int] NOT NULL,
	[Algorithm_ID] [int] NOT NULL,
	[Status] [bit] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Report](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Report_Type_ID] [tinyint] NOT NULL,
	[Description] [varchar](500) NOT NULL,
	[Reporter_User_ID] [int] NOT NULL,
	[Related_User_ID] [int] NULL,
	[Related_Content_ID] [int] NULL,
	[Related_Message_ID] [int] NULL,
	[Related_Comment_ID] [int] NULL,
	[Related_Hashtag_ID] [smallint] NULL,
	[Same_Report_Num] [int] NOT NULL,
	[Status] [bit] NOT NULL,
	[Short_Term_Resolved] [bit] NOT NULL,
	[Long_Term_Resolved] [bit] NOT NULL,
	[Creation_Date] [smalldatetime] NOT NULL,
	[Update_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Report_Type](
	[ID] [tinyint] IDENTITY(1,1) NOT NULL,
	[Category_Name] [varchar](100) NOT NULL,
	[Name] [varchar](100) NOT NULL,
	[Importance_Score] [tinyint] NOT NULL,
	[Deadline_Duration] [time](7) NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Request](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Sender_User_ID] [int] NULL,
	[Recevier_User_ID] [int] NULL,
	[Request_Status] [bit] NOT NULL,
	[Request_Date] [smalldatetime] NOT NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Settings](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[User_ID] [int] NOT NULL,
	[Selected_Account_Type] [bit] NOT NULL,
	[Selected_Themes] [bit] NOT NULL,
	[Selected_Language_ID] [tinyint] NOT NULL,
	[Selected_Location_ID] [smallint] NULL,
	[Mail_Notification] [bit] NOT NULL,
	[SMS_Notification] [bit] NOT NULL,
	[Device_Notification] [bit] NOT NULL,
	[Account_Deletion_Request] [bit] NULL
) ON [PRIMARY]
GO
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[User_Logs](
	[ID] [int] IDENTITY(1,1) NOT NULL,
	[Event_Type] [varchar](100) NOT NULL,
	[Event_Time] [smalldatetime] NOT NULL,
	[User_ID] [int] NOT NULL,
	[IP_Address] [varchar](100) NOT NULL,
	[Operaeting_System] [varchar](100) NOT NULL,
	[Device_Information] [varchar](100) NULL,
	[User_Browser] [varchar](100) NULL,
	[Login_Location_ID] [smallint] NOT NULL,
	[Login_Method] [varchar](100) NOT NULL,
	[Last_Login_Date] [smalldatetime] NOT NULL,
	[Last_Logout_Date] [smalldatetime] NOT NULL,
	[Last_Change_Date] [smalldatetime] NOT NULL,
	[Last_Password_Change_Date] [smalldatetime] NOT NULL,
	[Account_Deletion_Request] [bit] NULL,
	[Password_Reset_Request] [bit] NULL,
	[Login_Attempts_Count] [tinyint] NULL,
	[Account_Lockout_Status] [bit] NULL,
	[Security_Question_Answer] [varchar](500) NULL,
	[Security_Alerts] [bit] NULL
) ON [PRIMARY]
GO
ALTER TABLE [dbo].[AD] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Algorithm] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Analytics] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Blocking] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Blocking_Reason] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Comment] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Content] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Conversation] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Cookies] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Customer] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Follow] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Hashtag] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Hashtag_Category] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Language] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Liked] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Location] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Message] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Notification] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Recommendation_Content] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Recommendation_User] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Report] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Report_Type] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Request] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Settings] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[User_Logs] ADD PRIMARY KEY CLUSTERED 
(
	[ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Blocking_Reason] ADD UNIQUE NONCLUSTERED 
(
	[Category] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Blocking_Reason] ADD UNIQUE NONCLUSTERED 
(
	[Description] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Blocking_Reason] ADD UNIQUE NONCLUSTERED 
(
	[Name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Customer] ADD UNIQUE NONCLUSTERED 
(
	[Username] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Customer] ADD UNIQUE NONCLUSTERED 
(
	[Phone] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Customer] ADD UNIQUE NONCLUSTERED 
(
	[Email] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Hashtag] ADD UNIQUE NONCLUSTERED 
(
	[Name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Hashtag_Category] ADD UNIQUE NONCLUSTERED 
(
	[Name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Language] ADD UNIQUE NONCLUSTERED 
(
	[Name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Location] ADD UNIQUE NONCLUSTERED 
(
	[Country] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Location] ADD UNIQUE NONCLUSTERED 
(
	[Continent] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
SET ANSI_PADDING ON
GO
ALTER TABLE [dbo].[Report_Type] ADD UNIQUE NONCLUSTERED 
(
	[Name] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Settings] ADD UNIQUE NONCLUSTERED 
(
	[User_ID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((0)) FOR [AD_Status]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((20)) FOR [Target_Age_AVG]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((0)) FOR [Impressions]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((0)) FOR [View_Count]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((0)) FOR [Clikcs]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((0)) FOR [Conversions]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((5)) FOR [Budget]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((5)) FOR [Spend_Budget]
GO
ALTER TABLE [dbo].[AD] ADD  DEFAULT ((0)) FOR [Payment_Status]
GO
ALTER TABLE [dbo].[Algorithm] ADD  DEFAULT ((0)) FOR [Status]
GO
ALTER TABLE [dbo].[Algorithm] ADD  DEFAULT ((50)) FOR [User_Satisfaction]
GO
ALTER TABLE [dbo].[Algorithm] ADD  DEFAULT ((50)) FOR [Sensitivity]
GO
ALTER TABLE [dbo].[Algorithm] ADD  DEFAULT (getdate()) FOR [Creation_Date]
GO
ALTER TABLE [dbo].[Algorithm] ADD  DEFAULT (getdate()) FOR [Update_Date]
GO
ALTER TABLE [dbo].[Analytics] ADD  DEFAULT ((0)) FOR [Daily_New_Follower_Num]
GO
ALTER TABLE [dbo].[Analytics] ADD  DEFAULT ((0)) FOR [Dailty_Content_Num]
GO
ALTER TABLE [dbo].[Analytics] ADD  DEFAULT ((0)) FOR [Daily_Like_Num]
GO
ALTER TABLE [dbo].[Analytics] ADD  DEFAULT ((0)) FOR [Daily_Comment_Num]
GO
ALTER TABLE [dbo].[Analytics] ADD  DEFAULT ((0)) FOR [AD_Effectiveness]
GO
ALTER TABLE [dbo].[Analytics] ADD  DEFAULT ((50)) FOR [User_Loyality]
GO
ALTER TABLE [dbo].[Analytics] ADD  DEFAULT (getdate()) FOR [Analysis_Date]
GO
ALTER TABLE [dbo].[Blocking] ADD  DEFAULT (getdate()) FOR [Blocking_Start_Date]
GO
ALTER TABLE [dbo].[Blocking_Reason] ADD  DEFAULT ((1)) FOR [Usage_Frequency]
GO
ALTER TABLE [dbo].[Comment] ADD  DEFAULT ((0)) FOR [Like_Count]
GO
ALTER TABLE [dbo].[Comment] ADD  DEFAULT ((0)) FOR [Reply_Count]
GO
ALTER TABLE [dbo].[Comment] ADD  DEFAULT (getdate()) FOR [Comment_Date]
GO
ALTER TABLE [dbo].[Comment] ADD  DEFAULT (getdate()) FOR [Update_Date]
GO
ALTER TABLE [dbo].[Content] ADD  DEFAULT ((0)) FOR [View_Count]
GO
ALTER TABLE [dbo].[Content] ADD  DEFAULT ((0)) FOR [Like_Count]
GO
ALTER TABLE [dbo].[Content] ADD  DEFAULT ((0)) FOR [Comment_Count]
GO
ALTER TABLE [dbo].[Content] ADD  DEFAULT ((0)) FOR [Reported_Count]
GO
ALTER TABLE [dbo].[Content] ADD  DEFAULT (getdate()) FOR [Creation_Date]
GO
ALTER TABLE [dbo].[Content] ADD  DEFAULT (getdate()) FOR [Update_Date]
GO
ALTER TABLE [dbo].[Conversation] ADD  DEFAULT ('txt') FOR [Last_Message_Content_Type]
GO
ALTER TABLE [dbo].[Conversation] ADD  DEFAULT ((0)) FOR [isWatchlisted]
GO
ALTER TABLE [dbo].[Conversation] ADD  DEFAULT (getdate()) FOR [Last_Message_Date]
GO
ALTER TABLE [dbo].[Cookies] ADD  DEFAULT ((1)) FOR [Frequency_Of_Use]
GO
ALTER TABLE [dbo].[Cookies] ADD  DEFAULT (getdate()) FOR [Creation_Date]
GO
ALTER TABLE [dbo].[Cookies] ADD  DEFAULT (getdate()) FOR [Last_Access_Date]
GO
ALTER TABLE [dbo].[Cookies] ADD  DEFAULT (getdate()) FOR [Last_Update_Date]
GO
ALTER TABLE [dbo].[Cookies] ADD  DEFAULT (dateadd(day,(1),getdate())) FOR [Expiration_Date]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT ((0)) FOR [Complaint_Count]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT ((0)) FOR [Follower_Count]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT ((0)) FOR [Following_Count]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT ((0)) FOR [Content_Count]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT ((0)) FOR [Private_Account]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT ((1)) FOR [Account_Status]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT (getdate()) FOR [Registration_Date]
GO
ALTER TABLE [dbo].[Customer] ADD  DEFAULT (getdate()) FOR [Last_Login_Date]
GO
ALTER TABLE [dbo].[Follow] ADD  DEFAULT ((1)) FOR [Follow_Status]
GO
ALTER TABLE [dbo].[Follow] ADD  DEFAULT (getdate()) FOR [Follow_Start_Date]
GO
ALTER TABLE [dbo].[Hashtag] ADD  DEFAULT ((0)) FOR [Popularity_Score]
GO
ALTER TABLE [dbo].[Hashtag] ADD  DEFAULT ((0)) FOR [Usage_Count]
GO
ALTER TABLE [dbo].[Hashtag_Category] ADD  DEFAULT ((0)) FOR [Popularity_Score]
GO
ALTER TABLE [dbo].[Hashtag_Category] ADD  DEFAULT ((0)) FOR [isLimited]
GO
ALTER TABLE [dbo].[Liked] ADD  DEFAULT ((1)) FOR [Return_Frequency]
GO
ALTER TABLE [dbo].[Liked] ADD  DEFAULT (getdate()) FOR [Like_Date]
GO
ALTER TABLE [dbo].[Message] ADD  DEFAULT ('txt') FOR [Type]
GO
ALTER TABLE [dbo].[Message] ADD  DEFAULT ((0)) FOR [isSpam]
GO
ALTER TABLE [dbo].[Message] ADD  DEFAULT ((0)) FOR [isBlocking]
GO
ALTER TABLE [dbo].[Message] ADD  DEFAULT ((0)) FOR [isDeleted]
GO
ALTER TABLE [dbo].[Message] ADD  DEFAULT (getdate()) FOR [Creation_Date]
GO
ALTER TABLE [dbo].[Notification] ADD  DEFAULT (getdate()) FOR [Notification_Date]
GO
ALTER TABLE [dbo].[Report] ADD  DEFAULT ((1)) FOR [Same_Report_Num]
GO
ALTER TABLE [dbo].[Report] ADD  DEFAULT ((0)) FOR [Status]
GO
ALTER TABLE [dbo].[Report] ADD  DEFAULT ((0)) FOR [Short_Term_Resolved]
GO
ALTER TABLE [dbo].[Report] ADD  DEFAULT ((0)) FOR [Long_Term_Resolved]
GO
ALTER TABLE [dbo].[Report] ADD  DEFAULT (getdate()) FOR [Creation_Date]
GO
ALTER TABLE [dbo].[Report] ADD  DEFAULT (getdate()) FOR [Update_Date]
GO
ALTER TABLE [dbo].[Report_Type] ADD  DEFAULT ((50)) FOR [Importance_Score]
GO
ALTER TABLE [dbo].[Report_Type] ADD  DEFAULT ('96:00:00') FOR [Deadline_Duration]
GO
ALTER TABLE [dbo].[Request] ADD  DEFAULT ((1)) FOR [Request_Status]
GO
ALTER TABLE [dbo].[Request] ADD  DEFAULT (getdate()) FOR [Request_Date]
GO
ALTER TABLE [dbo].[Settings] ADD  DEFAULT ((0)) FOR [Selected_Account_Type]
GO
ALTER TABLE [dbo].[Settings] ADD  DEFAULT ((0)) FOR [Selected_Themes]
GO
ALTER TABLE [dbo].[Settings] ADD  CONSTRAINT [DF__Settings__Select__2610A626]  DEFAULT ((1)) FOR [Selected_Language_ID]
GO
ALTER TABLE [dbo].[Settings] ADD  DEFAULT ((1)) FOR [Mail_Notification]
GO
ALTER TABLE [dbo].[Settings] ADD  DEFAULT ((1)) FOR [SMS_Notification]
GO
ALTER TABLE [dbo].[Settings] ADD  DEFAULT ((1)) FOR [Device_Notification]
GO
ALTER TABLE [dbo].[User_Logs] ADD  DEFAULT (getdate()) FOR [Event_Time]
GO
ALTER TABLE [dbo].[User_Logs] ADD  DEFAULT ('Linux') FOR [Operaeting_System]
GO
ALTER TABLE [dbo].[User_Logs] ADD  DEFAULT (getdate()) FOR [Last_Login_Date]
GO
ALTER TABLE [dbo].[User_Logs] ADD  DEFAULT (getdate()) FOR [Last_Logout_Date]
GO
ALTER TABLE [dbo].[User_Logs] ADD  DEFAULT (getdate()) FOR [Last_Change_Date]
GO
ALTER TABLE [dbo].[User_Logs] ADD  DEFAULT (getdate()) FOR [Last_Password_Change_Date]
GO
ALTER TABLE [dbo].[AD]  WITH CHECK ADD FOREIGN KEY([Target_Hashtag_Category_ID])
REFERENCES [dbo].[Hashtag_Category] ([ID])
GO
ALTER TABLE [dbo].[AD]  WITH CHECK ADD FOREIGN KEY([Target_Language_ID])
REFERENCES [dbo].[Language] ([ID])
GO
ALTER TABLE [dbo].[AD]  WITH CHECK ADD FOREIGN KEY([Target_Location_ID])
REFERENCES [dbo].[Location] ([ID])
GO
ALTER TABLE [dbo].[Algorithm]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Analytics]  WITH CHECK ADD FOREIGN KEY([Most_Pop_Content_ID])
REFERENCES [dbo].[Content] ([ID])
GO
ALTER TABLE [dbo].[Analytics]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Blocking]  WITH CHECK ADD FOREIGN KEY([Blocked_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Blocking]  WITH CHECK ADD FOREIGN KEY([Blocking_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Blocking]  WITH CHECK ADD FOREIGN KEY([Blocking_Reason_ID])
REFERENCES [dbo].[Blocking_Reason] ([ID])
GO
ALTER TABLE [dbo].[Comment]  WITH CHECK ADD FOREIGN KEY([Content_ID])
REFERENCES [dbo].[Content] ([ID])
GO
ALTER TABLE [dbo].[Comment]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Content]  WITH CHECK ADD FOREIGN KEY([Location_ID])
REFERENCES [dbo].[Location] ([ID])
GO
ALTER TABLE [dbo].[Content]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Conversation]  WITH CHECK ADD FOREIGN KEY([Last_Message_ID])
REFERENCES [dbo].[Message] ([ID])
GO
ALTER TABLE [dbo].[Conversation]  WITH CHECK ADD FOREIGN KEY([Last_Message_Sender_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Conversation]  WITH CHECK ADD FOREIGN KEY([North_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Conversation]  WITH CHECK ADD FOREIGN KEY([South_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Cookies]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Customer]  WITH CHECK ADD FOREIGN KEY([Location_ID])
REFERENCES [dbo].[Location] ([ID])
GO
ALTER TABLE [dbo].[Follow]  WITH CHECK ADD FOREIGN KEY([Follower_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Follow]  WITH CHECK ADD FOREIGN KEY([Following_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Hashtag]  WITH CHECK ADD FOREIGN KEY([Hashtag_Category_ID])
REFERENCES [dbo].[Hashtag_Category] ([ID])
GO
ALTER TABLE [dbo].[Liked]  WITH CHECK ADD FOREIGN KEY([Liked_Comment_ID])
REFERENCES [dbo].[Comment] ([ID])
GO
ALTER TABLE [dbo].[Liked]  WITH CHECK ADD FOREIGN KEY([Liked_Content_ID])
REFERENCES [dbo].[Content] ([ID])
GO
ALTER TABLE [dbo].[Liked]  WITH CHECK ADD FOREIGN KEY([Liked_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Liked]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Message]  WITH CHECK ADD FOREIGN KEY([Location_ID])
REFERENCES [dbo].[Location] ([ID])
GO
ALTER TABLE [dbo].[Message]  WITH CHECK ADD FOREIGN KEY([Recipient_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Message]  WITH CHECK ADD FOREIGN KEY([Sender_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Message]  WITH CHECK ADD  CONSTRAINT [FK_Message_Conversation] FOREIGN KEY([Conversation_ID])
REFERENCES [dbo].[Conversation] ([ID])
GO
ALTER TABLE [dbo].[Message] CHECK CONSTRAINT [FK_Message_Conversation]
GO
ALTER TABLE [dbo].[Notification]  WITH CHECK ADD FOREIGN KEY([Related_Content_ID])
REFERENCES [dbo].[Content] ([ID])
GO
ALTER TABLE [dbo].[Notification]  WITH CHECK ADD FOREIGN KEY([Related_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Notification]  WITH CHECK ADD FOREIGN KEY([Related_Message_ID])
REFERENCES [dbo].[Message] ([ID])
GO
ALTER TABLE [dbo].[Notification]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Recommendation_Content]  WITH CHECK ADD FOREIGN KEY([Algorithm_ID])
REFERENCES [dbo].[Algorithm] ([ID])
GO
ALTER TABLE [dbo].[Recommendation_Content]  WITH CHECK ADD FOREIGN KEY([Recommendation_Content_ID])
REFERENCES [dbo].[Content] ([ID])
GO
ALTER TABLE [dbo].[Recommendation_Content]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Recommendation_User]  WITH CHECK ADD FOREIGN KEY([Algorithm_ID])
REFERENCES [dbo].[Algorithm] ([ID])
GO
ALTER TABLE [dbo].[Recommendation_User]  WITH CHECK ADD FOREIGN KEY([Recommendation_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Recommendation_User]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Report]  WITH CHECK ADD FOREIGN KEY([Related_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Report]  WITH CHECK ADD FOREIGN KEY([Related_Content_ID])
REFERENCES [dbo].[Content] ([ID])
GO
ALTER TABLE [dbo].[Report]  WITH CHECK ADD FOREIGN KEY([Related_Message_ID])
REFERENCES [dbo].[Message] ([ID])
GO
ALTER TABLE [dbo].[Report]  WITH CHECK ADD FOREIGN KEY([Related_Comment_ID])
REFERENCES [dbo].[Comment] ([ID])
GO
ALTER TABLE [dbo].[Report]  WITH CHECK ADD FOREIGN KEY([Related_Hashtag_ID])
REFERENCES [dbo].[Hashtag] ([ID])
GO
ALTER TABLE [dbo].[Report]  WITH CHECK ADD FOREIGN KEY([Report_Type_ID])
REFERENCES [dbo].[Report_Type] ([ID])
GO
ALTER TABLE [dbo].[Report]  WITH CHECK ADD FOREIGN KEY([Reporter_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Request]  WITH CHECK ADD FOREIGN KEY([Recevier_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Request]  WITH CHECK ADD FOREIGN KEY([Sender_User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[Settings]  WITH CHECK ADD FOREIGN KEY([Selected_Language_ID])
REFERENCES [dbo].[Language] ([ID])
GO
ALTER TABLE [dbo].[Settings]  WITH CHECK ADD FOREIGN KEY([Selected_Location_ID])
REFERENCES [dbo].[Location] ([ID])
GO
ALTER TABLE [dbo].[Settings]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[User_Logs]  WITH CHECK ADD FOREIGN KEY([Login_Location_ID])
REFERENCES [dbo].[Location] ([ID])
GO
ALTER TABLE [dbo].[User_Logs]  WITH CHECK ADD FOREIGN KEY([User_ID])
REFERENCES [dbo].[Customer] ([ID])
GO
ALTER TABLE [dbo].[AD]  WITH CHECK ADD CHECK  (([Content_Type]='voc' OR [Content_Type]='vid' OR [Content_Type]='img' OR [Content_Type]='txt'))
GO
ALTER TABLE [dbo].[Algorithm]  WITH CHECK ADD CHECK  (([Type]='Advertisement' OR [Type]='Recınnebdation' OR [Type]='Filtering' OR [Type]='Sorting'))
GO
ALTER TABLE [dbo].[Content]  WITH CHECK ADD CHECK  (([Type]='voc' OR [Type]='vid' OR [Type]='img' OR [Type]='txt'))
GO
ALTER TABLE [dbo].[Conversation]  WITH CHECK ADD CHECK  (([Last_Message_Content_Type]='voc' OR [Last_Message_Content_Type]='vid' OR [Last_Message_Content_Type]='img' OR [Last_Message_Content_Type]='txt'))
GO
ALTER TABLE [dbo].[Cookies]  WITH CHECK ADD CHECK  (([Cookie_Type]='Other' OR [Cookie_Type]='Secure' OR [Cookie_Type]='HTTP Only' OR [Cookie_Type]='Session' OR [Cookie_Type]='Same Site' OR [Cookie_Type]='Persistent'))
GO
ALTER TABLE [dbo].[Message]  WITH CHECK ADD CHECK  (([Type]='voc' OR [Type]='vid' OR [Type]='img' OR [Type]='txt'))
GO
ALTER TABLE [dbo].[User_Logs]  WITH CHECK ADD CHECK  (([Login_Method]='Other' OR [Login_Method]='Cookies' OR [Login_Method]='Two Factor' OR [Login_Method]='Social Media' OR [Login_Method]='Phone Number' OR [Login_Method]='Email Password'))
GO
