# Database Reference

Generated from the SQL Server 2022 schema **after migrations 001-008** on 2026-12-13. The final schema has **35 application tables**, **316 columns**, **74 foreign keys**, **35 primary keys**, **20 unique indexes** and **13 check constraints**. The 25-table base schema is in `DATABASES/sql/`; the ten migration tables are listed at the end of this page.

> The full-resolution diagram is [ERD.md](../DIAGRAMS/ERD.md); the quick map is [ERD-overview.md](../DIAGRAMS/ERD-overview.md).

## At a glance

| Item | Value |
| :--- | :--- |
| Application tables | 35 (25 base + 10 added by migrations; plus `sysdiagrams` helper) |
| Columns | 316 |
| Foreign keys | 74 (all `NO ACTION`) |
| Primary keys | 35 (clustered `ID` on every table) |
| Unique indexes | 20 (19 constraints + 1 filtered unique index on `Poll`) |
| Check constraints | 13 |
| Default constraints | 97 |
| Stored procedures | 8 total: 1 application procedure (`Create_User`) and 7 SSMS diagram helpers |
| Functions / views / triggers | 1 scalar diagram helper / none / none |
| Seed data | 560 demo customers plus minimal reference rows (languages, location) |
| Collation | `Turkish_CI_AS` |
| Migrations applied | `001`-`008` (forward-only, idempotent) |

## Entity groups

| Group | Tables |
| :--- | :--- |
| Users & social graph | `Customer`, `Settings`, `Follow`, `Request`, `Blocking`, `Blocking_Reason`, `Location`, `Language`, `Cookies`, `User_Logs` |
| Content & engagement | `Content`, `Comment`, `Liked`, `Hashtag`, `Hashtag_Category`, `Notification` |
| Bookmarks | `Bookmark`, `Bookmark_Collection` |
| Stories | `Story`, `Story_View` |
| Polls | `Poll`, `Poll_Option`, `Poll_Vote` |
| Mentions | `Mention` |
| Media | `Media`, `Media_Variant` |
| Messaging | `Conversation`, `Message` |
| Moderation | `Report`, `Report_Type` |
| Recommendations & analytics | `Algorithm`, `Analytics`, `Recommendation_Content`, `Recommendation_User` |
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
| 7 | `AD_Status` | `bit` | no | `((0))` |  |
| 8 | `Target_Age_AVG` | `tinyint` | no | `((20))` |  |
| 9 | `Target_Gender` | `bit` | yes |  |  |
| 10 | `Target_Location_ID` | `smallint` | yes |  | FK |
| 11 | `Target_Language_ID` | `tinyint` | yes |  | FK |
| 12 | `Target_Hashtag_Category_ID` | `tinyint` | yes |  | FK |
| 13 | `Impressions` | `int` | no | `((0))` |  |
| 14 | `View_Count` | `int` | no | `((0))` |  |
| 15 | `Clikcs` | `smallint` | no | `((0))` |  |
| 16 | `Conversions` | `smallint` | no | `((0))` |  |
| 17 | `Budget` | `money` | no | `((5))` |  |
| 18 | `Spend_Budget` | `money` | no | `((5))` |  |
| 19 | `Payment_Status` | `bit` | no | `((0))` |  |
| 20 | `Card_Number` | `int` | yes |  |  |
| 21 | `Card_Expiration_Date` | `date` | yes |  |  |
| 22 | `Card_Fullname` | `varchar(100)` | yes |  |  |
| 23 | `Card_CVC` | `tinyint` | yes |  |  |
| 24 | `Publish_Date` | `smalldatetime` | yes |  |  |
| 25 | `End_Date` | `smalldatetime` | yes |  |  |

**Primary key:** `ID`

### dbo.Algorithm

Per-user ranking/recommendation algorithm settings.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Type` | `varchar(100)` | no |  |  |
| 3 | `Name` | `varchar(100)` | no |  |  |
| 4 | `Description` | `varchar(500)` | no |  |  |
| 5 | `Status` | `bit` | no | `((0))` |  |
| 6 | `User_Satisfaction` | `tinyint` | no | `((50))` |  |
| 7 | `Sensitivity` | `tinyint` | no | `((50))` |  |
| 8 | `User_ID` | `int` | no |  | FK |
| 9 | `Creation_Date` | `smalldatetime` | no | `(getdate())` |  |
| 10 | `Update_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Referenced by:** `Recommendation_Content.Algorithm_ID`, `Recommendation_User.Algorithm_ID`

### dbo.Analytics

Daily per-user activity summary.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Most_Pop_Content_ID` | `int` | yes |  | FK |
| 4 | `Daily_New_Follower_Num` | `smallint` | no | `((0))` |  |
| 5 | `Dailty_Content_Num` | `tinyint` | no | `((0))` |  |
| 6 | `Daily_Like_Num` | `int` | no | `((0))` |  |
| 7 | `Daily_Comment_Num` | `smallint` | no | `((0))` |  |
| 8 | `AD_Effectiveness` | `tinyint` | no | `((0))` |  |
| 9 | `User_Loyality` | `tinyint` | no | `((50))` |  |
| 10 | `Analysis_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Blocking

Directed user-to-user blocks.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Blocking_User_ID` | `int` | no |  | FK |
| 3 | `Blocked_User_ID` | `int` | no |  | FK |
| 4 | `Blocking_Reason_ID` | `tinyint` | no |  | FK |
| 5 | `Blocking_Start_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Blocking_Reason

Lookup table for block reasons.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `tinyint` | no |  | PK |
| 2 | `Category` | `varchar(100)` | no |  | UK |
| 3 | `Name` | `varchar(100)` | no |  | UK |
| 4 | `Description` | `varchar(500)` | no |  | UK |
| 5 | `Usage_Frequency` | `int` | no | `((1))` |  |

**Primary key:** `ID`
**Unique:** `Category`; `Description`; `Name`
**Referenced by:** `Blocking.Blocking_Reason_ID`

### dbo.Bookmark

Saved content per user, optionally grouped into collections.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Content_ID` | `int` | no |  | FK |
| 4 | `Collection_ID` | `int` | yes |  | FK |
| 5 | `Note` | `varchar(500)` | yes |  |  |
| 6 | `Created_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Unique:** `User_ID, Content_ID`

### dbo.Bookmark_Collection

Named bookmark collections per user.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Name` | `varchar(100)` | no |  | UK |
| 4 | `Created_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Unique:** `User_ID, Name`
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
| 6 | `Like_Count` | `int` | no | `((0))` |  |
| 7 | `Reply_Count` | `int` | no | `((0))` |  |
| 8 | `Comment_Date` | `smalldatetime` | no | `(getdate())` |  |
| 9 | `Update_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Referenced by:** `Liked.Liked_Comment_ID`, `Mention.Comment_ID`, `Report.Related_Comment_ID`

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
| 10 | `View_Count` | `int` | no | `((0))` |  |
| 11 | `Like_Count` | `int` | no | `((0))` |  |
| 12 | `Comment_Count` | `int` | no | `((0))` |  |
| 13 | `Reported_Count` | `int` | no | `((0))` |  |
| 14 | `Creation_Date` | `smalldatetime` | no | `(getdate())` |  |
| 15 | `Update_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Referenced by:** `Analytics.Most_Pop_Content_ID`, `Bookmark.Content_ID`, `Comment.Content_ID`, `Liked.Liked_Content_ID`, `Media.Content_ID`, `Mention.Content_ID`, `Notification.Related_Content_ID`, `Poll.Content_ID`, `Recommendation_Content.Recommendation_Content_ID`, `Report.Related_Content_ID`

### dbo.Conversation

One-to-one conversation threads and read state.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `North_User_ID` | `int` | no |  | FK |
| 3 | `South_User_ID` | `int` | no |  | FK |
| 4 | `Last_Message_ID` | `int` | no |  | FK |
| 5 | `Last_Message_Sender_User_ID` | `int` | no |  | FK |
| 6 | `Last_Message_Content_Type` | `varchar(100)` | no | `('txt')` |  |
| 7 | `North_User_isRead` | `bit` | yes |  |  |
| 8 | `South_User_isRead` | `bit` | yes |  |  |
| 9 | `isWatchlisted` | `bit` | no | `((0))` |  |
| 10 | `Last_Message_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Referenced by:** `Message.Conversation_ID`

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
| 10 | `Frequency_Of_Use` | `tinyint` | no | `((1))` |  |
| 11 | `Security_Status` | `bit` | yes |  |  |
| 12 | `Creation_Date` | `smalldatetime` | no | `(getdate())` |  |
| 13 | `Last_Access_Date` | `smalldatetime` | no | `(getdate())` |  |
| 14 | `Last_Update_Date` | `smalldatetime` | no | `(getdate())` |  |
| 15 | `Expiration_Date` | `smalldatetime` | no | `(dateadd(day,(1),getdate()))` |  |

**Primary key:** `ID`

### dbo.Customer

User accounts, profiles and denormalized counters.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Username` | `varchar(100)` | no |  | UK |
| 3 | `Password` | `varchar(100)` | no |  |  |
| 4 | `Email` | `varchar(100)` | no |  | UK |
| 5 | `Phone` | `int` | no |  | UK |
| 6 | `Name` | `varchar(100)` | yes |  |  |
| 7 | `Surname` | `varchar(100)` | yes |  |  |
| 8 | `Birthday` | `smalldatetime` | yes |  |  |
| 9 | `Gender` | `bit` | yes |  |  |
| 10 | `Profile_Picture_URL` | `varchar(100)` | yes |  |  |
| 11 | `Biography` | `varchar(500)` | yes |  |  |
| 12 | `Location_ID` | `smallint` | yes |  | FK |
| 13 | `Complaint_Count` | `int` | no | `((0))` |  |
| 14 | `Follower_Count` | `int` | no | `((0))` |  |
| 15 | `Following_Count` | `int` | no | `((0))` |  |
| 16 | `Content_Count` | `int` | no | `((0))` |  |
| 17 | `Private_Account` | `bit` | no | `((0))` |  |
| 18 | `Account_Status` | `bit` | no | `((1))` |  |
| 19 | `Registration_Date` | `smalldatetime` | no | `(getdate())` |  |
| 20 | `Last_Login_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Unique:** `Username`; `Phone`; `Email`
**Referenced by:** `Algorithm.User_ID`, `Analytics.User_ID`, `Blocking.Blocked_User_ID`, `Blocking.Blocking_User_ID`, `Bookmark.User_ID`, `Bookmark_Collection.User_ID`, `Comment.User_ID`, `Content.User_ID`, `Conversation.Last_Message_Sender_User_ID`, `Conversation.North_User_ID`, `Conversation.South_User_ID`, `Cookies.User_ID`, `Follow.Follower_User_ID`, `Follow.Following_User_ID`, `Liked.Liked_User_ID`, `Liked.User_ID`, `Mention.Mentioned_User_ID`, `Message.Recipient_User_ID`, `Message.Sender_User_ID`, `Notification.Related_User_ID`, `Notification.User_ID`, `Poll.User_ID`, `Poll_Vote.User_ID`, `Recommendation_Content.User_ID`, `Recommendation_User.Recommendation_User_ID`, `Recommendation_User.User_ID`, `Report.Related_User_ID`, `Report.Reporter_User_ID`, `Request.Recevier_User_ID`, `Request.Sender_User_ID`, `Settings.User_ID`, `Story.User_ID`, `Story_View.Viewer_ID`, `User_Logs.User_ID`

### dbo.Follow

Directed follow edges between users.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Follower_User_ID` | `int` | yes |  | FK |
| 3 | `Following_User_ID` | `int` | yes |  | FK |
| 4 | `Follow_Status` | `bit` | no | `((1))` |  |
| 5 | `Follow_Start_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Hashtag

Hashtags and popularity metrics.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `smallint` | no |  | PK |
| 2 | `Name` | `varchar(100)` | no |  | UK |
| 3 | `Hashtag_Category_ID` | `tinyint` | no |  | FK |
| 4 | `Popularity_Score` | `int` | no | `((0))` |  |
| 5 | `Usage_Count` | `int` | no | `((0))` |  |

**Primary key:** `ID`
**Unique:** `Name`
**Referenced by:** `Report.Related_Hashtag_ID`

### dbo.Hashtag_Category

Hashtag categories and age limits.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `tinyint` | no |  | PK |
| 2 | `Name` | `varchar(100)` | no |  | UK |
| 3 | `Popularity_Score` | `int` | no | `((0))` |  |
| 4 | `isLimited` | `bit` | no | `((0))` |  |
| 5 | `Limit_Age` | `tinyint` | yes |  |  |

**Primary key:** `ID`
**Unique:** `Name`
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
**Unique:** `Name`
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
| 8 | `Time_Spent` | `time` | no |  |  |
| 9 | `Return_Frequency` | `tinyint` | no | `((1))` |  |
| 10 | `Like_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Location

Continent / country / city lookup.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `smallint` | no |  | PK |
| 2 | `Continent` | `varchar(100)` | no |  | UK |
| 3 | `Country` | `varchar(100)` | no |  | UK |
| 4 | `City` | `varchar(100)` | yes |  |  |
| 5 | `GMT_Difference` | `tinyint` | yes |  |  |

**Primary key:** `ID`
**Unique:** `Country`; `Continent`
**Referenced by:** `AD.Target_Location_ID`, `Content.Location_ID`, `Customer.Location_ID`, `Message.Location_ID`, `Settings.Selected_Location_ID`, `User_Logs.Login_Location_ID`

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
| 13 | `Created_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Referenced by:** `Media_Variant.Media_ID`

### dbo.Media_Variant

Renditions (thumbnail, small, medium, large) per media asset.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Media_ID` | `int` | no |  | FK |
| 3 | `Variant` | `varchar(30)` | no |  | UK |
| 4 | `Format` | `varchar(10)` | no |  | UK |
| 5 | `URL` | `varchar(500)` | no |  |  |
| 6 | `Width` | `smallint` | yes |  |  |
| 7 | `Height` | `smallint` | yes |  |  |
| 8 | `Bitrate_KBPS` | `int` | yes |  |  |
| 9 | `File_Size_KB` | `bigint` | yes |  |  |

**Primary key:** `ID`
**Unique:** `Media_ID, Variant, Format`

### dbo.Mention

Resolved @mentions in content, comments or messages.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Mentioned_User_ID` | `int` | no |  | FK |
| 3 | `Content_ID` | `int` | yes |  | FK |
| 4 | `Comment_ID` | `int` | yes |  | FK |
| 5 | `Message_ID` | `int` | yes |  | FK |
| 6 | `Created_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Message

Chat messages and their delivery state.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Conversation_ID` | `int` | yes |  | FK |
| 3 | `Sender_User_ID` | `int` | yes |  | FK |
| 4 | `Recipient_User_ID` | `int` | no |  | FK |
| 5 | `Type` | `varchar(100)` | no | `('txt')` |  |
| 6 | `Content_URL` | `varchar(500)` | yes |  |  |
| 7 | `Location_ID` | `smallint` | yes |  | FK |
| 8 | `Message_Status` | `bit` | yes |  |  |
| 9 | `isSpam` | `bit` | no | `((0))` |  |
| 10 | `isBlocking` | `bit` | no | `((0))` |  |
| 11 | `isDeleted` | `bit` | no | `((0))` |  |
| 12 | `Related_Hashtag_ID` | `smallint` | yes |  |  |
| 13 | `Creation_Date` | `smalldatetime` | no | `(getdate())` |  |
| 14 | `Deletion_Date` | `smalldatetime` | yes |  |  |

**Primary key:** `ID`
**Referenced by:** `Conversation.Last_Message_ID`, `Media.Message_ID`, `Mention.Message_ID`, `Notification.Related_Message_ID`, `Report.Related_Message_ID`

### dbo.Notification

In-app notifications.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `smallint` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Content_Type` | `varchar(100)` | yes |  |  |
| 4 | `Shorted_Content_URL` | `varchar(500)` | yes |  |  |
| 5 | `Related_Content_ID` | `int` | yes |  | FK |
| 6 | `Related_User_ID` | `int` | yes |  | FK |
| 7 | `Related_Message_ID` | `int` | yes |  | FK |
| 8 | `Related_Link` | `varchar(500)` | yes |  |  |
| 9 | `Read_Status` | `bit` | yes |  |  |
| 10 | `Notification_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Poll

Polls attached to a post (one per content item).

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Content_ID` | `int` | yes |  | FK |
| 3 | `User_ID` | `int` | no |  | FK |
| 4 | `Question` | `varchar(300)` | no |  |  |
| 5 | `Is_Multiple_Choice` | `bit` | no | `((0))` |  |
| 6 | `Ends_At` | `smalldatetime` | yes |  |  |
| 7 | `Created_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Unique:** `Content_ID`
**Referenced by:** `Poll_Option.Poll_ID`, `Poll_Vote.Poll_ID`

### dbo.Poll_Option

Ordered answer options for a poll.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Poll_ID` | `int` | no |  | FK |
| 3 | `Option_Text` | `varchar(150)` | no |  | UK |
| 4 | `Display_Order` | `tinyint` | no | `((0))` |  |
| 5 | `Vote_Count` | `int` | no | `((0))` |  |

**Primary key:** `ID`
**Unique:** `Poll_ID, Option_Text`
**Referenced by:** `Poll_Vote.Option_ID`

### dbo.Poll_Vote

One vote per option and user.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Poll_ID` | `int` | no |  | FK |
| 3 | `Option_ID` | `int` | no |  | FK |
| 4 | `User_ID` | `int` | no |  | FK |
| 5 | `Created_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Unique:** `Option_ID, User_ID`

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
| 10 | `Same_Report_Num` | `int` | no | `((1))` |  |
| 11 | `Status` | `bit` | no | `((0))` |  |
| 12 | `Short_Term_Resolved` | `bit` | no | `((0))` |  |
| 13 | `Long_Term_Resolved` | `bit` | no | `((0))` |  |
| 14 | `Creation_Date` | `smalldatetime` | no | `(getdate())` |  |
| 15 | `Update_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Report_Type

Lookup table for report reasons.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `tinyint` | no |  | PK |
| 2 | `Category_Name` | `varchar(100)` | no |  |  |
| 3 | `Name` | `varchar(100)` | no |  | UK |
| 4 | `Importance_Score` | `tinyint` | no | `((50))` |  |
| 5 | `Deadline_Duration` | `time` | no | `('04:00:00')` |  |

**Primary key:** `ID`
**Unique:** `Name`
**Referenced by:** `Report.Report_Type_ID`

### dbo.Request

Pending follow requests for private accounts.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Sender_User_ID` | `int` | yes |  | FK |
| 3 | `Recevier_User_ID` | `int` | yes |  | FK |
| 4 | `Request_Status` | `bit` | no | `((1))` |  |
| 5 | `Request_Date` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`

### dbo.Settings

Per-user preferences (one row per user).

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `User_ID` | `int` | no |  | FK |
| 3 | `Selected_Account_Type` | `bit` | no | `((0))` |  |
| 4 | `Selected_Themes` | `bit` | no | `((0))` |  |
| 5 | `Selected_Language_ID` | `tinyint` | no | `((1))` | FK |
| 6 | `Selected_Location_ID` | `smallint` | yes |  | FK |
| 7 | `Mail_Notification` | `bit` | no | `((1))` |  |
| 8 | `SMS_Notification` | `bit` | no | `((1))` |  |
| 9 | `Device_Notification` | `bit` | no | `((1))` |  |
| 10 | `Account_Deletion_Request` | `bit` | yes |  |  |

**Primary key:** `ID`
**Unique:** `User_ID`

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
| 8 | `Is_Archived` | `bit` | no | `((0))` |  |
| 9 | `Created_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Referenced by:** `Story_View.Story_ID`

### dbo.Story_View

Per-viewer seen state for stories.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Story_ID` | `int` | no |  | FK |
| 3 | `Viewer_ID` | `int` | no |  | FK |
| 4 | `Viewed_At` | `smalldatetime` | no | `(getdate())` |  |

**Primary key:** `ID`
**Unique:** `Story_ID, Viewer_ID`

### dbo.User_Logs

Login and account-security audit log.

| # | Column | Type | Null | Default | Key |
|---:|:---|:---|:---:|:---|:---:|
| 1 | `ID` | `int` | no |  | PK |
| 2 | `Event_Type` | `varchar(100)` | no |  |  |
| 3 | `Event_Time` | `smalldatetime` | no | `(getdate())` |  |
| 4 | `User_ID` | `int` | no |  | FK |
| 5 | `IP_Address` | `varchar(100)` | no |  |  |
| 6 | `Operaeting_System` | `varchar(100)` | no | `('Linux')` |  |
| 7 | `Device_Information` | `varchar(100)` | yes |  |  |
| 8 | `User_Browser` | `varchar(100)` | yes |  |  |
| 9 | `Login_Location_ID` | `smallint` | no |  | FK |
| 10 | `Login_Method` | `varchar(100)` | no |  |  |
| 11 | `Last_Login_Date` | `smalldatetime` | no | `(getdate())` |  |
| 12 | `Last_Logout_Date` | `smalldatetime` | no | `(getdate())` |  |
| 13 | `Last_Change_Date` | `smalldatetime` | no | `(getdate())` |  |
| 14 | `Last_Password_Change_Date` | `smalldatetime` | no | `(getdate())` |  |
| 15 | `Account_Deletion_Request` | `bit` | yes |  |  |
| 16 | `Password_Reset_Request` | `bit` | yes |  |  |
| 17 | `Login_Attempts_Count` | `tinyint` | yes |  |  |
| 18 | `Account_Lockout_Status` | `bit` | yes |  |  |
| 19 | `Security_Question_Answer` | `varchar(500)` | yes |  |  |
| 20 | `Security_Alerts` | `bit` | yes |  |  |

**Primary key:** `ID`

## Relationships

| Child table | Column | Parent table | Parent column | On delete |
| :--- | :--- | :--- | :--- | :--- |
| `AD` | `Target_Hashtag_Category_ID` | `Hashtag_Category` | `ID` | `no action` |
| `AD` | `Target_Language_ID` | `Language` | `ID` | `no action` |
| `AD` | `Target_Location_ID` | `Location` | `ID` | `no action` |
| `Algorithm` | `User_ID` | `Customer` | `ID` | `no action` |
| `Analytics` | `Most_Pop_Content_ID` | `Content` | `ID` | `no action` |
| `Analytics` | `User_ID` | `Customer` | `ID` | `no action` |
| `Blocking` | `Blocked_User_ID` | `Customer` | `ID` | `no action` |
| `Blocking` | `Blocking_User_ID` | `Customer` | `ID` | `no action` |
| `Blocking` | `Blocking_Reason_ID` | `Blocking_Reason` | `ID` | `no action` |
| `Bookmark` | `Collection_ID` | `Bookmark_Collection` | `ID` | `no action` |
| `Bookmark` | `Content_ID` | `Content` | `ID` | `no action` |
| `Bookmark` | `User_ID` | `Customer` | `ID` | `no action` |
| `Bookmark_Collection` | `User_ID` | `Customer` | `ID` | `no action` |
| `Comment` | `Content_ID` | `Content` | `ID` | `no action` |
| `Comment` | `User_ID` | `Customer` | `ID` | `no action` |
| `Content` | `Location_ID` | `Location` | `ID` | `no action` |
| `Content` | `User_ID` | `Customer` | `ID` | `no action` |
| `Conversation` | `Last_Message_ID` | `Message` | `ID` | `no action` |
| `Conversation` | `Last_Message_Sender_User_ID` | `Customer` | `ID` | `no action` |
| `Conversation` | `North_User_ID` | `Customer` | `ID` | `no action` |
| `Conversation` | `South_User_ID` | `Customer` | `ID` | `no action` |
| `Cookies` | `User_ID` | `Customer` | `ID` | `no action` |
| `Customer` | `Location_ID` | `Location` | `ID` | `no action` |
| `Follow` | `Follower_User_ID` | `Customer` | `ID` | `no action` |
| `Follow` | `Following_User_ID` | `Customer` | `ID` | `no action` |
| `Hashtag` | `Hashtag_Category_ID` | `Hashtag_Category` | `ID` | `no action` |
| `Liked` | `Liked_Comment_ID` | `Comment` | `ID` | `no action` |
| `Liked` | `Liked_Content_ID` | `Content` | `ID` | `no action` |
| `Liked` | `Liked_User_ID` | `Customer` | `ID` | `no action` |
| `Liked` | `User_ID` | `Customer` | `ID` | `no action` |
| `Media` | `Content_ID` | `Content` | `ID` | `no action` |
| `Media` | `Message_ID` | `Message` | `ID` | `no action` |
| `Media_Variant` | `Media_ID` | `Media` | `ID` | `no action` |
| `Mention` | `Comment_ID` | `Comment` | `ID` | `no action` |
| `Mention` | `Content_ID` | `Content` | `ID` | `no action` |
| `Mention` | `Mentioned_User_ID` | `Customer` | `ID` | `no action` |
| `Mention` | `Message_ID` | `Message` | `ID` | `no action` |
| `Message` | `Location_ID` | `Location` | `ID` | `no action` |
| `Message` | `Recipient_User_ID` | `Customer` | `ID` | `no action` |
| `Message` | `Sender_User_ID` | `Customer` | `ID` | `no action` |
| `Message` | `Conversation_ID` | `Conversation` | `ID` | `no action` |
| `Notification` | `Related_Content_ID` | `Content` | `ID` | `no action` |
| `Notification` | `Related_User_ID` | `Customer` | `ID` | `no action` |
| `Notification` | `Related_Message_ID` | `Message` | `ID` | `no action` |
| `Notification` | `User_ID` | `Customer` | `ID` | `no action` |
| `Poll` | `Content_ID` | `Content` | `ID` | `no action` |
| `Poll` | `User_ID` | `Customer` | `ID` | `no action` |
| `Poll_Option` | `Poll_ID` | `Poll` | `ID` | `no action` |
| `Poll_Vote` | `User_ID` | `Customer` | `ID` | `no action` |
| `Poll_Vote` | `Option_ID` | `Poll_Option` | `ID` | `no action` |
| `Poll_Vote` | `Poll_ID` | `Poll` | `ID` | `no action` |
| `Recommendation_Content` | `Algorithm_ID` | `Algorithm` | `ID` | `no action` |
| `Recommendation_Content` | `Recommendation_Content_ID` | `Content` | `ID` | `no action` |
| `Recommendation_Content` | `User_ID` | `Customer` | `ID` | `no action` |
| `Recommendation_User` | `Algorithm_ID` | `Algorithm` | `ID` | `no action` |
| `Recommendation_User` | `Recommendation_User_ID` | `Customer` | `ID` | `no action` |
| `Recommendation_User` | `User_ID` | `Customer` | `ID` | `no action` |
| `Report` | `Related_User_ID` | `Customer` | `ID` | `no action` |
| `Report` | `Related_Content_ID` | `Content` | `ID` | `no action` |
| `Report` | `Related_Message_ID` | `Message` | `ID` | `no action` |
| `Report` | `Related_Comment_ID` | `Comment` | `ID` | `no action` |
| `Report` | `Related_Hashtag_ID` | `Hashtag` | `ID` | `no action` |
| `Report` | `Report_Type_ID` | `Report_Type` | `ID` | `no action` |
| `Report` | `Reporter_User_ID` | `Customer` | `ID` | `no action` |
| `Request` | `Recevier_User_ID` | `Customer` | `ID` | `no action` |
| `Request` | `Sender_User_ID` | `Customer` | `ID` | `no action` |
| `Settings` | `Selected_Language_ID` | `Language` | `ID` | `no action` |
| `Settings` | `Selected_Location_ID` | `Location` | `ID` | `no action` |
| `Settings` | `User_ID` | `Customer` | `ID` | `no action` |
| `Story` | `User_ID` | `Customer` | `ID` | `no action` |
| `Story_View` | `Viewer_ID` | `Customer` | `ID` | `no action` |
| `Story_View` | `Story_ID` | `Story` | `ID` | `no action` |
| `User_Logs` | `Login_Location_ID` | `Location` | `ID` | `no action` |
| `User_Logs` | `User_ID` | `Customer` | `ID` | `no action` |

## Known issues and recommendations

1. **`BasicMedia_DB.bak` cannot be restored.** Its header describes a media set with two
   families, but only one ~3.1 MB file is published (the backup itself is 6.27 MB), so SQL
   Server raises error 3132. Use the SQL scripts in `DATABASES/sql/` instead. Advanced and
   Edu backups restore normally.
2. **Payment card data in `AD`.** `Card_Number`, `Card_Fullname`, `Card_Expiration_Date` and
   `Card_CVC` do not belong in this schema; use a payment provider token. `Card_CVC` is a
   `tinyint`, which cannot even hold a real CVC. Drop or ignore these columns in production.
3. **Password storage.** `Customer.Password` is a plain `varchar(100)` and the demo seed
   contains fake readable strings. Store Argon2id or bcrypt hashes from the application;
   never write plaintext.
4. **`Customer.Phone` is `int`.** Turkish mobile numbers such as `5xxxxxxxxx` exceed the
   `int` limit of 2,147,483,647. Widen to `bigint` or `varchar(20)` before production.
5. **Typos in identifiers.** `AD.Clikcs`, `Analytics.Dailty_Content_Num`,
   `User_Logs.Operaeting_System`, `Request.Recevier_User_ID` and the check value
   `Recınnebdation` (dotless i). Rename them in a dedicated migration, not in place.
6. **Location uniqueness is too strict.** `Location` has single-column unique constraints
   on both `Continent` and `Country`. That allows only one country per continent and one
   city per country. Review and replace them with a natural key such as
   `(Country, City)` before storing real geography.
7. **Denormalized counters.** `Customer.Follower_Count`, `Content.Like_Count` and similar
   columns must be updated by the application or by triggers; the schema ships no triggers.
8. **All foreign keys are `NO ACTION`.** Deletes must respect dependency order in the
   application, or be handled by explicit cleanup routines.
9. **`Notification.ID` is `smallint`** (32,767 rows). Widen to `int` before high-volume use.
10. **Collation.** The restored databases use `Turkish_CI_AS`; the Docker bootstrap creates
    `SocialMediaDB` with the same collation, so string comparisons behave consistently.

## Fixed by migrations

- **`007_fix_create_user.sql`** replaces `dbo.Create_User`. The original procedure never
  wrote `User_Logs.Login_Location_ID`, a `NOT NULL` column, so every registration failed
  that insert and still returned success. The new version writes the location, uses a
  transaction and rethrows errors.
- **`008_fix_report_type_default.sql`** replaces the invalid `'96:00:00'` default on
  `Report_Type.Deadline_Duration` (a `time` column cannot exceed `23:59:59`) with a valid
  four-hour default.

## Added by migrations

| Migration | Objects |
| :--- | :--- |
| `001_bookmarks.sql` | `Bookmark_Collection`, `Bookmark` |
| `002_stories.sql` | `Story`, `Story_View` |
| `003_polls.sql` | `Poll`, `Poll_Option`, `Poll_Vote` |
| `004_mentions.sql` | `Mention` |
| `005_media_variants.sql` | `Media`, `Media_Variant` |
| `006_indexes.sql` | Nonclustered indexes covering every FK and the hot paths (74 total after all migrations) |
| `007_fix_create_user.sql` | Corrected `dbo.Create_User` |
| `008_fix_report_type_default.sql` | Valid `Report_Type` deadline default |
