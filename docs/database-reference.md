# Database Reference

Generated from the SQL Server 2022 schema **after migrations `000`-`017`**. The final schema has **36 application tables**, **334 columns**, **77 foreign keys** and **21 unique indexes**. The 25-table base schema lives in `database/schema/`; the 11 feature tables and programmable objects are listed under [Repairs and additions](#repairs-and-additions).

> The full diagram is [erd.md](diagrams/erd.md); the relationship-only map is [erd-overview.md](diagrams/erd-overview.md). Table descriptions come from `docs/table-descriptions.json`.

## At a glance

| Item | Value |
| :--- | :--- |
| Application tables | 36 (25 base + 11 added by migrations; plus `Schema_Migrations`) |
| Columns | 334 |
| Foreign keys | 77 (all `NO ACTION`) |
| Primary keys | 36 domain tables, clustered `ID` |
| Unique indexes | 21 (18 constraints + 3 filtered) |
| Check constraints | 17 |
| Default constraints | 100 |
| Nonclustered indexes (excluding key constraints) | 83 |
| Stored procedures | 6 (`Create_User` + 5 atomic SPs) |
| Functions / views / triggers | 0 / 5 / 0 |
| Seed data | 560 demo customers plus minimal reference rows |
| Collation | `Turkish_CI_AS` |
| Migrations applied | 18 (`000`-`017`, forward-only, idempotent) |

## Entity groups

| Group | Tables |
| :--- | :--- |
| Users and social graph | `Customer`, `Settings`, `Follow`, `Request`, `Blocking`, `Blocking_Reason`, `Location`, `Language`, `Cookies`, `User_Logs` |
| Content and engagement | `Content`, `Comment`, `Liked`, `Hashtag`, `Hashtag_Category`, `Notification`, `Bookmark`, `Bookmark_Collection`, `Story`, `Story_View`, `Poll`, `Poll_Option`, `Poll_Vote`, `Mention`, `Media`, `Media_Variant`, `User_Timeline` |
| Messaging | `Conversation`, `Message` |
| Moderation | `Report`, `Report_Type` |
| Recommendations and analytics | `Algorithm`, `Analytics`, `Recommendation_Content`, `Recommendation_User` |
| Advertising | `AD` |

## Tables

### dbo.AD

Advertising campaigns, targeting and spend tracking.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Title` | `varchar(100)` | no |  |  |
| 3 | `Description` | `varchar(500)` | no |  |  |
| 4 | `Content_Type` | `varchar(100)` | yes |  |  |
| 5 | `Content_URL` | `varchar(500)` | yes |  |  |
| 6 | `AD_Link` | `varchar(500)` | yes |  |  |
| 7 | `AD_Status` | `bit` | no | ((0)) |  |
| 8 | `Target_Age_AVG` | `tinyint` | no | ((20)) |  |
| 9 | `Target_Gender` | `bit` | yes |  |  |
| 10 | `Target_Location_ID` | `smallint` | yes |  | FK |
| 11 | `Target_Language_ID` | `tinyint` | yes |  | FK |
| 12 | `Target_Hashtag_Category_ID` | `tinyint` | yes |  | FK |
| 13 | `Impressions` | `int` | no | ((0)) |  |
| 14 | `View_Count` | `int` | no | ((0)) |  |
| 15 | `Clicks` | `int` | no | ((0)) |  |
| 16 | `Conversions` | `int` | no | ((0)) |  |
| 17 | `Budget` | `money` | no | ((5)) |  |
| 18 | `Spend_Budget` | `money` | no | ((5)) |  |
| 19 | `Payment_Status` | `bit` | no | ((0)) |  |
| 20 | `Publish_Date` | `smalldatetime` | yes |  |  |
| 21 | `End_Date` | `smalldatetime` | yes |  |  |
| 22 | `Payment_Token` | `varchar(100)` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_AD_Status_Dates` | nonclustered | no | `AD_Status`, `Publish_Date`, `End_Date` |  |  |
| `IX_AD_TargetHashtagCategory` | nonclustered | no | `Target_Hashtag_Category_ID` |  |  |
| `IX_AD_TargetLanguage` | nonclustered | no | `Target_Language_ID` |  |  |
| `IX_AD_TargetLocation` | nonclustered | no | `Target_Location_ID` |  |  |

### dbo.Algorithm

Per-user ranking/recommendation algorithm settings.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Type` | `varchar(100)` | no |  |  |
| 3 | `Name` | `varchar(100)` | no |  |  |
| 4 | `Description` | `varchar(500)` | no |  |  |
| 5 | `Status` | `bit` | no | ((0)) |  |
| 6 | `User_Satisfaction` | `tinyint` | no | ((50)) |  |
| 7 | `Sensitivity` | `tinyint` | no | ((50)) |  |
| 8 | `User_ID` | `int` | no |  | FK |
| 9 | `Creation_Date` | `smalldatetime` | no | (getdate()) |  |
| 10 | `Update_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Referenced by:** `Recommendation_Content.Algorithm_ID`, `Recommendation_User.Algorithm_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Algorithm_User` | nonclustered | no | `User_ID` |  |  |

### dbo.Analytics

Daily per-user activity summary.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Most_Pop_Content_ID` | `int` | yes |  | FK |
| 4 | `Daily_New_Follower_Num` | `int` | no | ((0)) |  |
| 5 | `Daily_Content_Num` | `int` | no | ((0)) |  |
| 6 | `Daily_Like_Num` | `int` | no | ((0)) |  |
| 7 | `Daily_Comment_Num` | `int` | no | ((0)) |  |
| 8 | `AD_Effectiveness` | `tinyint` | no | ((0)) |  |
| 9 | `User_Loyality` | `tinyint` | no | ((50)) |  |
| 10 | `Analysis_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Analytics_MostContent` | nonclustered | no | `Most_Pop_Content_ID` |  |  |
| `IX_Analytics_User_Date` | nonclustered | no | `User_ID`, `Analysis_Date` |  |  |

### dbo.Blocking

Directed user-to-user blocks.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Blocking_User_ID` | `int` | no |  | FK |
| 3 | `Blocked_User_ID` | `int` | no |  | FK |
| 4 | `Blocking_Reason_ID` | `tinyint` | no |  | FK |
| 5 | `Blocking_Start_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Blocking_BlockedUser` | nonclustered | no | `Blocked_User_ID` |  |  |
| `IX_Blocking_BlockingUser` | nonclustered | no | `Blocking_User_ID`, `Blocking_Start_Date` |  |  |
| `IX_Blocking_Reason` | nonclustered | no | `Blocking_Reason_ID` |  |  |

### dbo.Blocking_Reason

Lookup table for block reasons.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `tinyint` | no |  | PK |
| 2 | `Category` | `varchar(100)` | no |  | UK |
| 3 | `Name` | `varchar(100)` | no |  | UK |
| 4 | `Description` | `varchar(500)` | no |  | UK |
| 5 | `Usage_Frequency` | `int` | no | ((1)) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Category`, `Name`, `Description`
**Referenced by:** `Blocking.Blocking_Reason_ID`

### dbo.Bookmark

Saved content per user, optionally grouped into collections.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK, UK |
| 3 | `Content_ID` | `int` | no |  | FK, UK |
| 4 | `Collection_ID` | `int` | yes |  | FK |
| 5 | `Note` | `varchar(500)` | yes |  |  |
| 6 | `Created_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `User_ID`, `Content_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Bookmark_Collection` | nonclustered | no | `Collection_ID` |  |  |
| `IX_Bookmark_Content` | nonclustered | no | `Content_ID` |  |  |
| `IX_Bookmark_User_Created` | nonclustered | no | `User_ID`, `Created_At` |  |  |

### dbo.Bookmark_Collection

Named bookmark collections per user.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK, UK |
| 3 | `Name` | `varchar(100)` | no |  | UK |
| 4 | `Created_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `User_ID`, `Name`
**Referenced by:** `Bookmark.Collection_ID`

### dbo.Comment

Comments and threaded replies on content.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Content_ID` | `int` | yes |  | FK |
| 4 | `Reply_Comment_ID` | `int` | yes |  |  |
| 5 | `Content_Hashtags` | `varchar(500)` | yes |  |  |
| 6 | `Like_Count` | `int` | no | ((0)) |  |
| 7 | `Reply_Count` | `int` | no | ((0)) |  |
| 8 | `Comment_Date` | `smalldatetime` | no | (getdate()) |  |
| 9 | `Update_Date` | `smalldatetime` | no | (getdate()) |  |
| 10 | `Deleted_At` | `datetime2(3)` | yes |  |  |
| 11 | `Updated_At` | `datetime2(3)` | yes |  |  |
| 12 | `Row_Version` | `timestamp` | no |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Referenced by:** `Liked.Liked_Comment_ID`, `Mention.Comment_ID`, `Report.Related_Comment_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Comment_Active_Content` | nonclustered | no | `Content_ID`, `Comment_Date` |  | ([Deleted_At] IS NULL) |
| `IX_Comment_Content_Date` | nonclustered | no | `Content_ID`, `Comment_Date` | `User_ID`, `Like_Count` |  |
| `IX_Comment_Reply` | nonclustered | no | `Reply_Comment_ID` |  |  |
| `IX_Comment_User` | nonclustered | no | `User_ID`, `Comment_Date` |  |  |

### dbo.Content

Posts (text, image, video, voice) and engagement counters.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Title` | `varchar(100)` | yes |  |  |
| 4 | `Description` | `varchar(500)` | yes |  |  |
| 5 | `Type` | `varchar(100)` | no |  |  |
| 6 | `Content_URL` | `varchar(500)` | no |  |  |
| 7 | `Location_ID` | `smallint` | yes |  | FK |
| 8 | `Hashtags` | `varchar(500)` | yes |  |  |
| 9 | `Tagged_Users` | `varchar(500)` | yes |  |  |
| 10 | `View_Count` | `int` | no | ((0)) |  |
| 11 | `Like_Count` | `int` | no | ((0)) |  |
| 12 | `Comment_Count` | `int` | no | ((0)) |  |
| 13 | `Reported_Count` | `int` | no | ((0)) |  |
| 14 | `Creation_Date` | `smalldatetime` | no | (getdate()) |  |
| 15 | `Update_Date` | `smalldatetime` | no | (getdate()) |  |
| 16 | `Deleted_At` | `datetime2(3)` | yes |  |  |
| 17 | `Updated_At` | `datetime2(3)` | yes |  |  |
| 18 | `Row_Version` | `timestamp` | no |  |  |
| 19 | `Metadata_JSON` | `nvarchar(max)` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Referenced by:** `Analytics.Most_Pop_Content_ID`, `Bookmark.Content_ID`, `Comment.Content_ID`, `Liked.Liked_Content_ID`, `Media.Content_ID`, `Mention.Content_ID`, `Notification.Related_Content_ID`, `Poll.Content_ID`, `Recommendation_Content.Recommendation_Content_ID`, `Report.Related_Content_ID`, `User_Timeline.Content_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Content_Active_Feed` | nonclustered | no | `User_ID`, `Creation_Date`, `ID` | `Type`, `Like_Count`, `Comment_Count` | ([Deleted_At] IS NULL) |
| `IX_Content_Creation` | nonclustered | no | `Creation_Date` | `User_ID`, `Type` |  |
| `IX_Content_Location` | nonclustered | no | `Location_ID` |  |  |
| `IX_Content_User_Creation` | nonclustered | no | `User_ID`, `Creation_Date` | `Type`, `View_Count`, `Like_Count`, `Comment_Count` |  |

### dbo.Conversation

One-to-one conversation threads and read state.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `North_User_ID` | `int` | no |  | FK |
| 3 | `South_User_ID` | `int` | no |  | FK |
| 4 | `Last_Message_ID` | `int` | no |  | FK |
| 5 | `Last_Message_Sender_User_ID` | `int` | no |  | FK |
| 6 | `Last_Message_Content_Type` | `varchar(100)` | no | ('txt') |  |
| 7 | `North_User_isRead` | `bit` | yes |  |  |
| 8 | `South_User_isRead` | `bit` | yes |  |  |
| 9 | `isWatchlisted` | `bit` | no | ((0)) |  |
| 10 | `Last_Message_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Referenced by:** `Message.Conversation_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Conversation_LastMessage` | nonclustered | no | `Last_Message_ID` |  |  |
| `IX_Conversation_LastSender` | nonclustered | no | `Last_Message_Sender_User_ID` |  |  |
| `IX_Conversation_North` | nonclustered | no | `North_User_ID`, `Last_Message_Date` |  |  |
| `IX_Conversation_South` | nonclustered | no | `South_User_ID`, `Last_Message_Date` |  |  |

### dbo.Cookies

Cookie/session metadata (legacy, see modernization notes).

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Created_By_Application` | `varchar(100)` | no |  |  |
| 4 | `Cookie_Type` | `varchar(100)` | no |  |  |
| 5 | `Purpose_Of` | `varchar(100)` | no |  |  |
| 6 | `Description` | `varchar(500)` | no |  |  |
| 7 | `Value` | `varchar(500)` | no |  |  |
| 8 | `Source_URL` | `varchar(500)` | no |  |  |
| 9 | `File_Location_On_Users_Device_URL` | `varchar(500)` | no |  |  |
| 10 | `Frequency_Of_Use` | `tinyint` | no | ((1)) |  |
| 11 | `Security_Status` | `bit` | yes |  |  |
| 12 | `Creation_Date` | `smalldatetime` | no | (getdate()) |  |
| 13 | `Last_Access_Date` | `smalldatetime` | no | (getdate()) |  |
| 14 | `Last_Update_Date` | `smalldatetime` | no | (getdate()) |  |
| 15 | `Expiration_Date` | `smalldatetime` | no | (dateadd(day,(1),getdate())) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Cookies_User` | nonclustered | no | `User_ID` |  |  |

### dbo.Customer

User accounts, profiles and denormalized counters.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Username` | `varchar(100)` | no |  | UK |
| 3 | `Password_Hash` | `varchar(255)` | no |  |  |
| 4 | `Email` | `varchar(100)` | no |  | UK |
| 5 | `Phone` | `varchar(20)` | no |  | UK |
| 6 | `Name` | `varchar(100)` | yes |  |  |
| 7 | `Surname` | `varchar(100)` | yes |  |  |
| 8 | `Birthday` | `smalldatetime` | yes |  |  |
| 9 | `Gender` | `bit` | yes |  |  |
| 10 | `Profile_Picture_URL` | `varchar(100)` | yes |  |  |
| 11 | `Biography` | `varchar(500)` | yes |  |  |
| 12 | `Location_ID` | `smallint` | yes |  | FK |
| 13 | `Complaint_Count` | `int` | no | ((0)) |  |
| 14 | `Follower_Count` | `int` | no | ((0)) |  |
| 15 | `Following_Count` | `int` | no | ((0)) |  |
| 16 | `Content_Count` | `int` | no | ((0)) |  |
| 17 | `Private_Account` | `bit` | no | ((0)) |  |
| 18 | `Account_Status` | `bit` | no | ((1)) |  |
| 19 | `Registration_Date` | `smalldatetime` | no | (getdate()) |  |
| 20 | `Last_Login_Date` | `smalldatetime` | no | (getdate()) |  |
| 21 | `Deleted_At` | `datetime2(3)` | yes |  |  |
| 22 | `Updated_At` | `datetime2(3)` | yes |  |  |
| 23 | `Row_Version` | `timestamp` | no |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Username`, `Email`, `Phone`
**Referenced by:** `Algorithm.User_ID`, `Analytics.User_ID`, `Blocking.Blocked_User_ID`, `Blocking.Blocking_User_ID`, `Bookmark.User_ID`, `Bookmark_Collection.User_ID`, `Comment.User_ID`, `Content.User_ID`, `Conversation.Last_Message_Sender_User_ID`, `Conversation.North_User_ID`, `Conversation.South_User_ID`, `Cookies.User_ID`, `Follow.Follower_User_ID`, `Follow.Following_User_ID`, `Liked.Liked_User_ID`, `Liked.User_ID`, `Mention.Mentioned_User_ID`, `Message.Recipient_User_ID`, `Message.Sender_User_ID`, `Notification.Related_User_ID`, `Notification.User_ID`, `Poll.User_ID`, `Poll_Vote.User_ID`, `Recommendation_Content.User_ID`, `Recommendation_User.Recommendation_User_ID`, `Recommendation_User.User_ID`, `Report.Related_User_ID`, `Report.Reporter_User_ID`, `Request.Receiver_User_ID`, `Request.Sender_User_ID`, `Settings.User_ID`, `Story.User_ID`, `Story_View.Viewer_ID`, `User_Logs.User_ID`, `User_Timeline.Author_User_ID`, `User_Timeline.User_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Customer_Active_Username` | nonclustered | no | `Username` | `Account_Status`, `Private_Account` | ([Deleted_At] IS NULL) |
| `IX_Customer_Location` | nonclustered | no | `Location_ID` |  |  |

### dbo.Follow

Directed follow edges between users.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Follower_User_ID` | `int` | yes |  | FK |
| 3 | `Following_User_ID` | `int` | yes |  | FK |
| 4 | `Follow_Status` | `bit` | no | ((1)) |  |
| 5 | `Follow_Start_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Follow_Follower` | nonclustered | no | `Follower_User_ID`, `Follow_Start_Date` | `Following_User_ID`, `Follow_Status` |  |
| `IX_Follow_Following` | nonclustered | no | `Following_User_ID` | `Follower_User_ID` |  |

### dbo.Hashtag

Hashtags and popularity metrics.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `smallint` | no |  | PK |
| 2 | `Name` | `varchar(100)` | no |  | UK |
| 3 | `Hashtag_Category_ID` | `tinyint` | no |  | FK |
| 4 | `Popularity_Score` | `int` | no | ((0)) |  |
| 5 | `Usage_Count` | `int` | no | ((0)) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Name`
**Referenced by:** `Report.Related_Hashtag_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Hashtag_Category` | nonclustered | no | `Hashtag_Category_ID` |  |  |

### dbo.Hashtag_Category

Hashtag categories and age limits.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `tinyint` | no |  | PK |
| 2 | `Name` | `varchar(100)` | no |  | UK |
| 3 | `Popularity_Score` | `int` | no | ((0)) |  |
| 4 | `isLimited` | `bit` | no | ((0)) |  |
| 5 | `Limit_Age` | `tinyint` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Name`
**Referenced by:** `AD.Target_Hashtag_Category_ID`, `Hashtag.Hashtag_Category_ID`

### dbo.Language

Language lookup table.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `tinyint` | no |  | PK |
| 2 | `Name` | `varchar(100)` | no |  | UK |
| 3 | `Direction` | `bit` | yes |  |  |
| 4 | `Population` | `int` | yes |  |  |
| 5 | `Creation_Date` | `smalldatetime` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Name`
**Referenced by:** `AD.Target_Language_ID`, `Settings.Selected_Language_ID`

### dbo.Liked

Likes on content, comments or users.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Liked_User_ID` | `int` | yes |  | FK |
| 4 | `Liked_Content_ID` | `int` | yes |  | FK |
| 5 | `Liked_Comment_ID` | `int` | yes |  | FK |
| 6 | `Hashtags` | `varchar(500)` | yes |  |  |
| 7 | `Content_Type` | `varchar(100)` | no |  |  |
| 8 | `Time_Spent` | `time(7)` | no |  |  |
| 9 | `Return_Frequency` | `tinyint` | no | ((1)) |  |
| 10 | `Like_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Liked_Comment` | nonclustered | no | `Liked_Comment_ID` |  |  |
| `IX_Liked_Content` | nonclustered | no | `Liked_Content_ID` | `User_ID` |  |
| `IX_Liked_LikedUser` | nonclustered | no | `Liked_User_ID` |  |  |
| `IX_Liked_User` | nonclustered | no | `User_ID`, `Like_Date` |  |  |

### dbo.Location

Continent / country / city lookup.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `smallint` | no |  | PK |
| 2 | `Continent` | `varchar(100)` | no |  | UK |
| 3 | `Country` | `varchar(100)` | no |  | UK |
| 4 | `City` | `varchar(100)` | yes |  | UK |
| 5 | `GMT_Difference` | `tinyint` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Continent`, `Country`, `City`
**Referenced by:** `AD.Target_Location_ID`, `Content.Location_ID`, `Customer.Location_ID`, `Message.Location_ID`, `Settings.Selected_Location_ID`, `User_Logs.Login_Location_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `UQ_Location_Country_Level` | nonclustered | yes | `Continent`, `Country` |  | ([City] IS NULL) |
| `UQ_Location_Place` | nonclustered | yes | `Continent`, `Country`, `City` |  | ([City] IS NOT NULL) |

### dbo.Media

Media assets attached to content or messages.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Content_ID` | `int` | yes |  | FK |
| 3 | `Message_ID` | `int` | yes |  | FK |
| 4 | `Media_Type` | `varchar(20)` | no |  |  |
| 5 | `Storage_Key` | `varchar(500)` | no |  |  |
| 6 | `Original_URL` | `varchar(500)` | yes |  |  |
| 7 | `Mime_Type` | `varchar(100)` | yes |  |  |
| 8 | `Width` | `smallint` | yes |  |  |
| 9 | `Height` | `smallint` | yes |  |  |
| 10 | `Duration_Seconds` | `int` | yes |  |  |
| 11 | `File_Size_KB` | `bigint` | yes |  |  |
| 12 | `Checksum` | `char(64)` | yes |  |  |
| 13 | `Created_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Referenced by:** `Media_Variant.Media_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Media_Checksum` | nonclustered | no | `Checksum` |  |  |
| `IX_Media_Content` | nonclustered | no | `Content_ID` |  |  |
| `IX_Media_Message` | nonclustered | no | `Message_ID` |  |  |

### dbo.Media_Variant

Renditions (thumbnail, small, medium, large) per media asset.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Media_ID` | `int` | no |  | FK, UK |
| 3 | `Variant` | `varchar(30)` | no |  | UK |
| 4 | `Format` | `varchar(10)` | no |  | UK |
| 5 | `URL` | `varchar(500)` | no |  |  |
| 6 | `Width` | `smallint` | yes |  |  |
| 7 | `Height` | `smallint` | yes |  |  |
| 8 | `Bitrate_KBPS` | `int` | yes |  |  |
| 9 | `File_Size_KB` | `bigint` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Media_ID`, `Variant`, `Format`

### dbo.Mention

Resolved @mentions in content, comments or messages.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Mentioned_User_ID` | `int` | no |  | FK |
| 3 | `Content_ID` | `int` | yes |  | FK |
| 4 | `Comment_ID` | `int` | yes |  | FK |
| 5 | `Message_ID` | `int` | yes |  | FK |
| 6 | `Created_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Mention_Comment` | nonclustered | no | `Comment_ID` |  |  |
| `IX_Mention_Content` | nonclustered | no | `Content_ID` |  |  |
| `IX_Mention_Message` | nonclustered | no | `Message_ID` |  |  |
| `IX_Mention_User_Created` | nonclustered | no | `Mentioned_User_ID`, `Created_At` |  |  |

### dbo.Message

Chat messages and their delivery state.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Conversation_ID` | `int` | yes |  | FK |
| 3 | `Sender_User_ID` | `int` | yes |  | FK |
| 4 | `Recipient_User_ID` | `int` | no |  | FK |
| 5 | `Type` | `varchar(100)` | no | ('txt') |  |
| 6 | `Content_URL` | `varchar(500)` | yes |  |  |
| 7 | `Location_ID` | `smallint` | yes |  | FK |
| 8 | `Message_Status` | `bit` | yes |  |  |
| 9 | `isSpam` | `bit` | no | ((0)) |  |
| 10 | `isBlocking` | `bit` | no | ((0)) |  |
| 11 | `isDeleted` | `bit` | no | ((0)) |  |
| 12 | `Related_Hashtag_ID` | `smallint` | yes |  |  |
| 13 | `Creation_Date` | `smalldatetime` | no | (getdate()) |  |
| 14 | `Deletion_Date` | `smalldatetime` | yes |  |  |
| 15 | `Deleted_At` | `datetime2(3)` | yes |  |  |
| 16 | `Updated_At` | `datetime2(3)` | yes |  |  |
| 17 | `Row_Version` | `timestamp` | no |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Referenced by:** `Conversation.Last_Message_ID`, `Media.Message_ID`, `Mention.Message_ID`, `Notification.Related_Message_ID`, `Report.Related_Message_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Message_Active_Conversation` | nonclustered | no | `Conversation_ID`, `Creation_Date` |  | ([Deleted_At] IS NULL AND [isDeleted]=(0)) |
| `IX_Message_Conversation_Date` | nonclustered | no | `Conversation_ID`, `Creation_Date` | `Sender_User_ID`, `Type`, `Message_Status` |  |
| `IX_Message_Location` | nonclustered | no | `Location_ID` |  |  |
| `IX_Message_Recipient` | nonclustered | no | `Recipient_User_ID`, `Creation_Date` |  |  |
| `IX_Message_Sender` | nonclustered | no | `Sender_User_ID`, `Creation_Date` |  |  |

### dbo.Notification

In-app notifications.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Content_Type` | `varchar(100)` | yes |  |  |
| 4 | `Shorted_Content_URL` | `varchar(500)` | yes |  |  |
| 5 | `Related_Content_ID` | `int` | yes |  | FK |
| 6 | `Related_User_ID` | `int` | yes |  | FK |
| 7 | `Related_Message_ID` | `int` | yes |  | FK |
| 8 | `Related_Link` | `varchar(500)` | yes |  |  |
| 9 | `Read_Status` | `bit` | yes |  |  |
| 10 | `Notification_Date` | `smalldatetime` | no | (getdate()) |  |
| 11 | `Payload_JSON` | `nvarchar(max)` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Notification_Content` | nonclustered | no | `Related_Content_ID` |  |  |
| `IX_Notification_Message` | nonclustered | no | `Related_Message_ID` |  |  |
| `IX_Notification_RelatedUser` | nonclustered | no | `Related_User_ID` |  |  |
| `IX_Notification_User_Read` | nonclustered | no | `User_ID`, `Read_Status`, `Notification_Date` |  |  |

### dbo.Poll

Polls attached to a post (one per content item).

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Content_ID` | `int` | yes |  | FK, UK |
| 3 | `User_ID` | `int` | no |  | FK |
| 4 | `Question` | `varchar(300)` | no |  |  |
| 5 | `Is_Multiple_Choice` | `bit` | no | ((0)) |  |
| 6 | `Ends_At` | `smalldatetime` | yes |  |  |
| 7 | `Created_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Content_ID`
**Referenced by:** `Poll_Option.Poll_ID`, `Poll_Vote.Poll_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Poll_User` | nonclustered | no | `User_ID`, `Created_At` |  |  |
| `UX_Poll_Content` | nonclustered | yes | `Content_ID` |  | ([Content_ID] IS NOT NULL) |

### dbo.Poll_Option

Ordered answer options for a poll.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Poll_ID` | `int` | no |  | FK, UK |
| 3 | `Option_Text` | `varchar(150)` | no |  | UK |
| 4 | `Display_Order` | `tinyint` | no | ((0)) |  |
| 5 | `Vote_Count` | `int` | no | ((0)) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Poll_ID`, `Option_Text`
**Referenced by:** `Poll_Vote.Option_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Poll_Option_Poll_Order` | nonclustered | no | `Poll_ID`, `Display_Order` |  |  |

### dbo.Poll_Vote

One vote per option and user.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Poll_ID` | `int` | no |  | FK |
| 3 | `Option_ID` | `int` | no |  | FK, UK |
| 4 | `User_ID` | `int` | no |  | FK, UK |
| 5 | `Created_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Option_ID`, `User_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Poll_Vote_Poll_User` | nonclustered | no | `Poll_ID`, `User_ID` |  |  |
| `IX_Poll_Vote_User` | nonclustered | no | `User_ID`, `Created_At` |  |  |

### dbo.Recommendation_Content

Recommended content per user and algorithm.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Recommendation_Content_ID` | `int` | no |  | FK |
| 4 | `Algorithm_ID` | `int` | no |  | FK |
| 5 | `Status` | `bit` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Recommendation_Content_Algorithm` | nonclustered | no | `Algorithm_ID` |  |  |
| `IX_Recommendation_Content_Target` | nonclustered | no | `Recommendation_Content_ID` |  |  |
| `IX_Recommendation_Content_User` | nonclustered | no | `User_ID`, `Status` | `Recommendation_Content_ID`, `Algorithm_ID` |  |

### dbo.Recommendation_User

Recommended users per user and algorithm.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Recommendation_User_ID` | `int` | no |  | FK |
| 4 | `Algorithm_ID` | `int` | no |  | FK |
| 5 | `Status` | `bit` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Recommendation_User_Algorithm` | nonclustered | no | `Algorithm_ID` |  |  |
| `IX_Recommendation_User_Target` | nonclustered | no | `Recommendation_User_ID` |  |  |
| `IX_Recommendation_User_User` | nonclustered | no | `User_ID`, `Status` | `Recommendation_User_ID`, `Algorithm_ID` |  |

### dbo.Report

Moderation reports and resolution state.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Report_Type_ID` | `tinyint` | no |  | FK |
| 3 | `Description` | `varchar(500)` | no |  |  |
| 4 | `Reporter_User_ID` | `int` | no |  | FK |
| 5 | `Related_User_ID` | `int` | yes |  | FK |
| 6 | `Related_Content_ID` | `int` | yes |  | FK |
| 7 | `Related_Message_ID` | `int` | yes |  | FK |
| 8 | `Related_Comment_ID` | `int` | yes |  | FK |
| 9 | `Related_Hashtag_ID` | `smallint` | yes |  | FK |
| 10 | `Same_Report_Num` | `int` | no | ((1)) |  |
| 11 | `Status` | `bit` | no | ((0)) |  |
| 12 | `Short_Term_Resolved` | `bit` | no | ((0)) |  |
| 13 | `Long_Term_Resolved` | `bit` | no | ((0)) |  |
| 14 | `Creation_Date` | `smalldatetime` | no | (getdate()) |  |
| 15 | `Update_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Report_RelatedComment` | nonclustered | no | `Related_Comment_ID` |  |  |
| `IX_Report_RelatedContent` | nonclustered | no | `Related_Content_ID` |  |  |
| `IX_Report_RelatedHashtag` | nonclustered | no | `Related_Hashtag_ID` |  |  |
| `IX_Report_RelatedMessage` | nonclustered | no | `Related_Message_ID` |  |  |
| `IX_Report_RelatedUser` | nonclustered | no | `Related_User_ID` |  |  |
| `IX_Report_Reporter` | nonclustered | no | `Reporter_User_ID`, `Creation_Date` |  |  |
| `IX_Report_Status_Date` | nonclustered | no | `Status`, `Creation_Date` | `Report_Type_ID`, `Reporter_User_ID` |  |
| `IX_Report_Type` | nonclustered | no | `Report_Type_ID` |  |  |

### dbo.Report_Type

Lookup table for report reasons.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `tinyint` | no |  | PK |
| 2 | `Category_Name` | `varchar(100)` | no |  |  |
| 3 | `Name` | `varchar(100)` | no |  | UK |
| 4 | `Importance_Score` | `tinyint` | no | ((50)) |  |
| 5 | `Deadline_Duration` | `time(7)` | no | ('04:00:00') |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Name`
**Referenced by:** `Report.Report_Type_ID`

### dbo.Request

Pending follow requests for private accounts.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Sender_User_ID` | `int` | yes |  | FK |
| 3 | `Receiver_User_ID` | `int` | yes |  | FK |
| 4 | `Request_Status` | `bit` | no | ((1)) |  |
| 5 | `Request_Date` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Request_Receiver` | nonclustered | no | `Receiver_User_ID`, `Request_Status` |  |  |
| `IX_Request_Sender` | nonclustered | no | `Sender_User_ID` |  |  |

### dbo.Settings

Per-user preferences (one row per user).

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK, UK |
| 3 | `Selected_Account_Type` | `bit` | no | ((0)) |  |
| 4 | `Selected_Themes` | `bit` | no | ((0)) |  |
| 5 | `Selected_Language_ID` | `tinyint` | no | ((1)) | FK |
| 6 | `Selected_Location_ID` | `smallint` | yes |  | FK |
| 7 | `Mail_Notification` | `bit` | no | ((1)) |  |
| 8 | `SMS_Notification` | `bit` | no | ((1)) |  |
| 9 | `Device_Notification` | `bit` | no | ((1)) |  |
| 10 | `Account_Deletion_Request` | `bit` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `User_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Settings_Language` | nonclustered | no | `Selected_Language_ID` |  |  |
| `IX_Settings_Location` | nonclustered | no | `Selected_Location_ID` |  |  |

### dbo.Story

24-hour stories with expiry and archive state.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Media_URL` | `varchar(500)` | no |  |  |
| 4 | `Thumbnail_URL` | `varchar(500)` | yes |  |  |
| 5 | `Caption` | `varchar(500)` | yes |  |  |
| 6 | `Duration_Seconds` | `tinyint` | yes |  |  |
| 7 | `Expires_At` | `smalldatetime` | no |  |  |
| 8 | `Is_Archived` | `bit` | no | ((0)) |  |
| 9 | `Created_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Referenced by:** `Story_View.Story_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Story_User_Expiry` | nonclustered | no | `User_ID`, `Expires_At` | `Is_Archived` |  |

### dbo.Story_View

Per-viewer seen state for stories.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Story_ID` | `int` | no |  | FK, UK |
| 3 | `Viewer_ID` | `int` | no |  | FK, UK |
| 4 | `Viewed_At` | `smalldatetime` | no | (getdate()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `Story_ID`, `Viewer_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_Story_View_Viewer` | nonclustered | no | `Viewer_ID`, `Viewed_At` |  |  |

### dbo.User_Logs

Login and account-security audit log.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Event_Type` | `varchar(100)` | no |  |  |
| 3 | `Event_Time` | `smalldatetime` | no | (getdate()) |  |
| 4 | `User_ID` | `int` | no |  | FK |
| 5 | `IP_Address` | `varchar(100)` | no |  |  |
| 6 | `Operating_System` | `varchar(100)` | no | ('Linux') |  |
| 7 | `Device_Information` | `varchar(100)` | yes |  |  |
| 8 | `User_Browser` | `varchar(100)` | yes |  |  |
| 9 | `Login_Location_ID` | `smallint` | no |  | FK |
| 10 | `Login_Method` | `varchar(100)` | no |  |  |
| 11 | `Last_Login_Date` | `smalldatetime` | no | (getdate()) |  |
| 12 | `Last_Logout_Date` | `smalldatetime` | no | (getdate()) |  |
| 13 | `Last_Change_Date` | `smalldatetime` | no | (getdate()) |  |
| 14 | `Last_Password_Change_Date` | `smalldatetime` | no | (getdate()) |  |
| 15 | `Account_Deletion_Request` | `bit` | yes |  |  |
| 16 | `Password_Reset_Request` | `bit` | yes |  |  |
| 17 | `Login_Attempts_Count` | `tinyint` | yes |  |  |
| 18 | `Account_Lockout_Status` | `bit` | yes |  |  |
| 19 | `Security_Question_Answer` | `varchar(500)` | yes |  |  |
| 20 | `Security_Alerts` | `bit` | yes |  |  |

**Primary key:** `ID`
**Identity:** `ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_User_Logs_Location` | nonclustered | no | `Login_Location_ID` |  |  |
| `IX_User_Logs_User_Time` | nonclustered | no | `User_ID`, `Event_Time` |  |  |

### dbo.User_Timeline

Pre-computed hybrid fan-out home feed entries per viewer.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `bigint` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK, UK |
| 3 | `Content_ID` | `int` | no |  | FK, UK |
| 4 | `Author_User_ID` | `int` | no |  | FK |
| 5 | `Source` | `varchar(20)` | no | ('follow') |  |
| 6 | `Rank_Score` | `decimal(9,4)` | no | ((1.0000)) |  |
| 7 | `Created_At` | `datetime2(3)` | no | (sysutcdatetime()) |  |

**Primary key:** `ID`
**Identity:** `ID`
**Unique columns:** `User_ID`, `Content_ID`

**Indexes**

| Name | Type | Unique | Columns | Included | Filter |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `IX_User_Timeline_Author` | nonclustered | no | `Author_User_ID` |  |  |
| `IX_User_Timeline_Content` | nonclustered | no | `Content_ID` |  |  |
| `IX_User_Timeline_Feed` | nonclustered | no | `User_ID`, `Created_At`, `ID` | `Content_ID`, `Author_User_ID`, `Rank_Score`, `Source` |  |

## Relationships

| Child table | Column | Parent table | Parent column | On delete | On update |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `AD` | `Target_Hashtag_Category_ID` | `Hashtag_Category` | `ID` | `no action` | `no action` |
| `AD` | `Target_Language_ID` | `Language` | `ID` | `no action` | `no action` |
| `AD` | `Target_Location_ID` | `Location` | `ID` | `no action` | `no action` |
| `Algorithm` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Analytics` | `Most_Pop_Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Analytics` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Blocking` | `Blocked_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Blocking` | `Blocking_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Blocking` | `Blocking_Reason_ID` | `Blocking_Reason` | `ID` | `no action` | `no action` |
| `Bookmark` | `Collection_ID` | `Bookmark_Collection` | `ID` | `no action` | `no action` |
| `Bookmark` | `Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Bookmark` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Bookmark_Collection` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Comment` | `Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Comment` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Content` | `Location_ID` | `Location` | `ID` | `no action` | `no action` |
| `Content` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Conversation` | `Last_Message_ID` | `Message` | `ID` | `no action` | `no action` |
| `Conversation` | `Last_Message_Sender_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Conversation` | `North_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Conversation` | `South_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Cookies` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Customer` | `Location_ID` | `Location` | `ID` | `no action` | `no action` |
| `Follow` | `Follower_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Follow` | `Following_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Hashtag` | `Hashtag_Category_ID` | `Hashtag_Category` | `ID` | `no action` | `no action` |
| `Liked` | `Liked_Comment_ID` | `Comment` | `ID` | `no action` | `no action` |
| `Liked` | `Liked_Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Liked` | `Liked_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Liked` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Media` | `Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Media` | `Message_ID` | `Message` | `ID` | `no action` | `no action` |
| `Media_Variant` | `Media_ID` | `Media` | `ID` | `no action` | `no action` |
| `Mention` | `Comment_ID` | `Comment` | `ID` | `no action` | `no action` |
| `Mention` | `Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Mention` | `Mentioned_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Mention` | `Message_ID` | `Message` | `ID` | `no action` | `no action` |
| `Message` | `Conversation_ID` | `Conversation` | `ID` | `no action` | `no action` |
| `Message` | `Location_ID` | `Location` | `ID` | `no action` | `no action` |
| `Message` | `Recipient_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Message` | `Sender_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Notification` | `Related_Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Notification` | `Related_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Notification` | `Related_Message_ID` | `Message` | `ID` | `no action` | `no action` |
| `Notification` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Poll` | `Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Poll` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Poll_Option` | `Poll_ID` | `Poll` | `ID` | `no action` | `no action` |
| `Poll_Vote` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Poll_Vote` | `Option_ID` | `Poll_Option` | `ID` | `no action` | `no action` |
| `Poll_Vote` | `Poll_ID` | `Poll` | `ID` | `no action` | `no action` |
| `Recommendation_Content` | `Algorithm_ID` | `Algorithm` | `ID` | `no action` | `no action` |
| `Recommendation_Content` | `Recommendation_Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Recommendation_Content` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Recommendation_User` | `Algorithm_ID` | `Algorithm` | `ID` | `no action` | `no action` |
| `Recommendation_User` | `Recommendation_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Recommendation_User` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Report` | `Related_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Report` | `Related_Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `Report` | `Related_Message_ID` | `Message` | `ID` | `no action` | `no action` |
| `Report` | `Related_Comment_ID` | `Comment` | `ID` | `no action` | `no action` |
| `Report` | `Related_Hashtag_ID` | `Hashtag` | `ID` | `no action` | `no action` |
| `Report` | `Report_Type_ID` | `Report_Type` | `ID` | `no action` | `no action` |
| `Report` | `Reporter_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Request` | `Receiver_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Request` | `Sender_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Settings` | `Selected_Language_ID` | `Language` | `ID` | `no action` | `no action` |
| `Settings` | `Selected_Location_ID` | `Location` | `ID` | `no action` | `no action` |
| `Settings` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Story` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Story_View` | `Viewer_ID` | `Customer` | `ID` | `no action` | `no action` |
| `Story_View` | `Story_ID` | `Story` | `ID` | `no action` | `no action` |
| `User_Logs` | `Login_Location_ID` | `Location` | `ID` | `no action` | `no action` |
| `User_Logs` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `User_Timeline` | `Author_User_ID` | `Customer` | `ID` | `no action` | `no action` |
| `User_Timeline` | `Content_ID` | `Content` | `ID` | `no action` | `no action` |
| `User_Timeline` | `User_ID` | `Customer` | `ID` | `no action` | `no action` |

## Known considerations

1. **Password hashing.** `Customer.Password_Hash` is `varchar(255)` for Argon2id/bcrypt
   hashes; the legacy demo seed rows still hold synthetic placeholder strings. Always hash
   passwords in the application layer before calling `dbo.Create_User`.
2. **Dynamic Data Masking (DDM).** `Customer.Email`, `Customer.Phone`, and
   `User_Logs.IP_Address` are masked by default and `UNMASK` is denied to `smdb_reader`.
   DDM is a presentation safeguard, not encryption at rest — pair with TDE or Always
   Encrypted for regulated production workloads.
3. **All foreign keys are `NO ACTION`.** Soft deletes (`Deleted_At` + `sp_Soft_Delete_Content`)
   are preferred over hard deletes; physical purges must follow FK dependency order.
4. **Collation.** Both SQL sources and reference `.bak` files use `Turkish_CI_AS`.
5. **Data layer only.** This repository ships the SQL Server schema, views, stored
   procedures, security roles, migrations, and verification suite — no HTTP API or worker.

## Repairs and additions

| Migration | Change |
| :--- | :--- |
| `000_migration_ledger.sql` | Adds `dbo.Schema_Migrations` |
| `001_bookmarks.sql` | Adds `Bookmark_Collection`, `Bookmark` |
| `002_stories.sql` | Adds `Story`, `Story_View` |
| `003_polls.sql` | Adds `Poll`, `Poll_Option`, `Poll_Vote` |
| `004_mentions.sql` | Adds `Mention` |
| `005_media_variants.sql` | Adds `Media`, `Media_Variant` |
| `006_indexes.sql` | Adds FK, feed, messaging and moderation indexes |
| `007_fix_create_user.sql` | Repairs `dbo.Create_User` (location, transaction, errors) |
| `008_fix_report_type_default.sql` | Replaces `96:00:00` with `04:00:00` |
| `009_rename_identifiers.sql` | Fixes `Clikcs`, `Dailty_Content_Num`, `Operaeting_System`, `Recevier_User_ID` and the algorithm check value |
| `010_phone_as_text.sql` | `Customer.Phone` becomes `varchar(20)` with a format check |
| `011_location_natural_key.sql` | Replaces over-strict country/continent keys with natural keys |
| `012_payment_token.sql` | Drops four `AD.Card_*` columns and adds `AD.Payment_Token` |
| `013_widen_narrow_columns.sql` | Widens `Notification.ID` and counters to `int` |
| `014_soft_deletes_and_audit_columns.sql` | Adds `Deleted_At`, `Updated_At`, `Row_Version` and filtered active-row indexes |
| `015_password_hash_and_ddm.sql` | Renames/widens `Password_Hash` (`varchar(255)`) and adds DDM on Email/Phone/IP |
| `016_views_and_atomic_procedures.sql` | Adds 5 read views and 5 transactional SPs (feed, like, follow, DM, soft delete) |
| `017_feed_timeline_and_json_metadata.sql` | Adds `dbo.User_Timeline` hybrid feed table and `ISJSON` metadata columns |
