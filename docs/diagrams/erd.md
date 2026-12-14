# Entity Relationship Diagram

Complete Mermaid ERD generated from the SQL Server 2022 schema after migrations `000`-`017`. It covers 36 application tables, 334 columns and 77 foreign keys. The migration ledger and the SSMS helper table are excluded.

`PK` primary key, `FK` foreign key, `UK` unique key. `||--o{` is a nullable relationship; `||--|{` is required.
A relationship-only overview is in [erd-overview.md](erd-overview.md).

```mermaid
erDiagram
    AD {
        int ID PK
        varchar Title
        varchar Description
        varchar Content_Type
        varchar Content_URL
        varchar AD_Link
        bit AD_Status
        tinyint Target_Age_AVG
        bit Target_Gender
        smallint Target_Location_ID FK
        tinyint Target_Language_ID FK
        tinyint Target_Hashtag_Category_ID FK
        int Impressions
        int View_Count
        int Clicks
        int Conversions
        money Budget
        money Spend_Budget
        bit Payment_Status
        smalldatetime Publish_Date
        smalldatetime End_Date
        varchar Payment_Token
    }

    Algorithm {
        int ID PK
        varchar Type
        varchar Name
        varchar Description
        bit Status
        tinyint User_Satisfaction
        tinyint Sensitivity
        int User_ID FK
        smalldatetime Creation_Date
        smalldatetime Update_Date
    }

    Analytics {
        int ID PK
        int User_ID FK
        int Most_Pop_Content_ID FK
        int Daily_New_Follower_Num
        int Daily_Content_Num
        int Daily_Like_Num
        int Daily_Comment_Num
        tinyint AD_Effectiveness
        tinyint User_Loyality
        smalldatetime Analysis_Date
    }

    Blocking {
        int ID PK
        int Blocking_User_ID FK
        int Blocked_User_ID FK
        tinyint Blocking_Reason_ID FK
        smalldatetime Blocking_Start_Date
    }

    Blocking_Reason {
        tinyint ID PK
        varchar Category UK
        varchar Name UK
        varchar Description UK
        int Usage_Frequency
    }

    Bookmark {
        int ID PK
        int User_ID FK, UK
        int Content_ID FK, UK
        int Collection_ID FK
        varchar Note
        smalldatetime Created_At
    }

    Bookmark_Collection {
        int ID PK
        int User_ID FK, UK
        varchar Name UK
        smalldatetime Created_At
    }

    Comment {
        int ID PK
        int User_ID FK
        int Content_ID FK
        int Reply_Comment_ID
        varchar Content_Hashtags
        int Like_Count
        int Reply_Count
        smalldatetime Comment_Date
        smalldatetime Update_Date
        datetime2 Deleted_At
        datetime2 Updated_At
        timestamp Row_Version
    }

    Content {
        int ID PK
        int User_ID FK
        varchar Title
        varchar Description
        varchar Type
        varchar Content_URL
        smallint Location_ID FK
        varchar Hashtags
        varchar Tagged_Users
        int View_Count
        int Like_Count
        int Comment_Count
        int Reported_Count
        smalldatetime Creation_Date
        smalldatetime Update_Date
        datetime2 Deleted_At
        datetime2 Updated_At
        timestamp Row_Version
        nvarchar Metadata_JSON
    }

    Conversation {
        int ID PK
        int North_User_ID FK
        int South_User_ID FK
        int Last_Message_ID FK
        int Last_Message_Sender_User_ID FK
        varchar Last_Message_Content_Type
        bit North_User_isRead
        bit South_User_isRead
        bit isWatchlisted
        smalldatetime Last_Message_Date
    }

    Cookies {
        int ID PK
        int User_ID FK
        varchar Created_By_Application
        varchar Cookie_Type
        varchar Purpose_Of
        varchar Description
        varchar Value
        varchar Source_URL
        varchar File_Location_On_Users_Device_URL
        tinyint Frequency_Of_Use
        bit Security_Status
        smalldatetime Creation_Date
        smalldatetime Last_Access_Date
        smalldatetime Last_Update_Date
        smalldatetime Expiration_Date
    }

    Customer {
        int ID PK
        varchar Username UK
        varchar Password_Hash
        varchar Email UK
        varchar Phone UK
        varchar Name
        varchar Surname
        smalldatetime Birthday
        bit Gender
        varchar Profile_Picture_URL
        varchar Biography
        smallint Location_ID FK
        int Complaint_Count
        int Follower_Count
        int Following_Count
        int Content_Count
        bit Private_Account
        bit Account_Status
        smalldatetime Registration_Date
        smalldatetime Last_Login_Date
        datetime2 Deleted_At
        datetime2 Updated_At
        timestamp Row_Version
    }

    Follow {
        int ID PK
        int Follower_User_ID FK
        int Following_User_ID FK
        bit Follow_Status
        smalldatetime Follow_Start_Date
    }

    Hashtag {
        smallint ID PK
        varchar Name UK
        tinyint Hashtag_Category_ID FK
        int Popularity_Score
        int Usage_Count
    }

    Hashtag_Category {
        tinyint ID PK
        varchar Name UK
        int Popularity_Score
        bit isLimited
        tinyint Limit_Age
    }

    Language {
        tinyint ID PK
        varchar Name UK
        bit Direction
        int Population
        smalldatetime Creation_Date
    }

    Liked {
        int ID PK
        int User_ID FK
        int Liked_User_ID FK
        int Liked_Content_ID FK
        int Liked_Comment_ID FK
        varchar Hashtags
        varchar Content_Type
        time Time_Spent
        tinyint Return_Frequency
        smalldatetime Like_Date
    }

    Location {
        smallint ID PK
        varchar Continent UK
        varchar Country UK
        varchar City UK
        tinyint GMT_Difference
    }

    Media {
        int ID PK
        int Content_ID FK
        int Message_ID FK
        varchar Media_Type
        varchar Storage_Key
        varchar Original_URL
        varchar Mime_Type
        smallint Width
        smallint Height
        int Duration_Seconds
        bigint File_Size_KB
        char Checksum
        smalldatetime Created_At
    }

    Media_Variant {
        int ID PK
        int Media_ID FK, UK
        varchar Variant UK
        varchar Format UK
        varchar URL
        smallint Width
        smallint Height
        int Bitrate_KBPS
        bigint File_Size_KB
    }

    Mention {
        int ID PK
        int Mentioned_User_ID FK
        int Content_ID FK
        int Comment_ID FK
        int Message_ID FK
        smalldatetime Created_At
    }

    Message {
        int ID PK
        int Conversation_ID FK
        int Sender_User_ID FK
        int Recipient_User_ID FK
        varchar Type
        varchar Content_URL
        smallint Location_ID FK
        bit Message_Status
        bit isSpam
        bit isBlocking
        bit isDeleted
        smallint Related_Hashtag_ID
        smalldatetime Creation_Date
        smalldatetime Deletion_Date
        datetime2 Deleted_At
        datetime2 Updated_At
        timestamp Row_Version
    }

    Notification {
        int ID PK
        int User_ID FK
        varchar Content_Type
        varchar Shorted_Content_URL
        int Related_Content_ID FK
        int Related_User_ID FK
        int Related_Message_ID FK
        varchar Related_Link
        bit Read_Status
        smalldatetime Notification_Date
        nvarchar Payload_JSON
    }

    Poll {
        int ID PK
        int Content_ID FK, UK
        int User_ID FK
        varchar Question
        bit Is_Multiple_Choice
        smalldatetime Ends_At
        smalldatetime Created_At
    }

    Poll_Option {
        int ID PK
        int Poll_ID FK, UK
        varchar Option_Text UK
        tinyint Display_Order
        int Vote_Count
    }

    Poll_Vote {
        int ID PK
        int Poll_ID FK
        int Option_ID FK, UK
        int User_ID FK, UK
        smalldatetime Created_At
    }

    Recommendation_Content {
        int ID PK
        int User_ID FK
        int Recommendation_Content_ID FK
        int Algorithm_ID FK
        bit Status
    }

    Recommendation_User {
        int ID PK
        int User_ID FK
        int Recommendation_User_ID FK
        int Algorithm_ID FK
        bit Status
    }

    Report {
        int ID PK
        tinyint Report_Type_ID FK
        varchar Description
        int Reporter_User_ID FK
        int Related_User_ID FK
        int Related_Content_ID FK
        int Related_Message_ID FK
        int Related_Comment_ID FK
        smallint Related_Hashtag_ID FK
        int Same_Report_Num
        bit Status
        bit Short_Term_Resolved
        bit Long_Term_Resolved
        smalldatetime Creation_Date
        smalldatetime Update_Date
    }

    Report_Type {
        tinyint ID PK
        varchar Category_Name
        varchar Name UK
        tinyint Importance_Score
        time Deadline_Duration
    }

    Request {
        int ID PK
        int Sender_User_ID FK
        int Receiver_User_ID FK
        bit Request_Status
        smalldatetime Request_Date
    }

    Settings {
        int ID PK
        int User_ID FK, UK
        bit Selected_Account_Type
        bit Selected_Themes
        tinyint Selected_Language_ID FK
        smallint Selected_Location_ID FK
        bit Mail_Notification
        bit SMS_Notification
        bit Device_Notification
        bit Account_Deletion_Request
    }

    Story {
        int ID PK
        int User_ID FK
        varchar Media_URL
        varchar Thumbnail_URL
        varchar Caption
        tinyint Duration_Seconds
        smalldatetime Expires_At
        bit Is_Archived
        smalldatetime Created_At
    }

    Story_View {
        int ID PK
        int Story_ID FK, UK
        int Viewer_ID FK, UK
        smalldatetime Viewed_At
    }

    User_Logs {
        int ID PK
        varchar Event_Type
        smalldatetime Event_Time
        int User_ID FK
        varchar IP_Address
        varchar Operating_System
        varchar Device_Information
        varchar User_Browser
        smallint Login_Location_ID FK
        varchar Login_Method
        smalldatetime Last_Login_Date
        smalldatetime Last_Logout_Date
        smalldatetime Last_Change_Date
        smalldatetime Last_Password_Change_Date
        bit Account_Deletion_Request
        bit Password_Reset_Request
        tinyint Login_Attempts_Count
        bit Account_Lockout_Status
        varchar Security_Question_Answer
        bit Security_Alerts
    }

    User_Timeline {
        bigint ID PK
        int User_ID FK, UK
        int Content_ID FK, UK
        int Author_User_ID FK
        varchar Source
        decimal Rank_Score
        datetime2 Created_At
    }

    Hashtag_Category ||--o{ AD : "Target_Hashtag_Category_ID"
    Language ||--o{ AD : "Target_Language_ID"
    Location ||--o{ AD : "Target_Location_ID"
    Customer ||--|{ Algorithm : "User_ID"
    Content ||--o{ Analytics : "Most_Pop_Content_ID"
    Customer ||--|{ Analytics : "User_ID"
    Blocking_Reason ||--|{ Blocking : "Blocking_Reason_ID"
    Customer ||--|{ Blocking : "Blocked_User_ID"
    Customer ||--|{ Blocking : "Blocking_User_ID"
    Bookmark_Collection ||--o{ Bookmark : "Collection_ID"
    Content ||--|{ Bookmark : "Content_ID"
    Customer ||--|{ Bookmark : "User_ID"
    Customer ||--|{ Bookmark_Collection : "User_ID"
    Content ||--o{ Comment : "Content_ID"
    Customer ||--|{ Comment : "User_ID"
    Customer ||--|{ Content : "User_ID"
    Location ||--o{ Content : "Location_ID"
    Customer ||--|{ Conversation : "Last_Message_Sender_User_ID"
    Customer ||--|{ Conversation : "North_User_ID"
    Customer ||--|{ Conversation : "South_User_ID"
    Message ||--|{ Conversation : "Last_Message_ID"
    Customer ||--|{ Cookies : "User_ID"
    Location ||--o{ Customer : "Location_ID"
    Customer ||--o{ Follow : "Follower_User_ID"
    Customer ||--o{ Follow : "Following_User_ID"
    Hashtag_Category ||--|{ Hashtag : "Hashtag_Category_ID"
    Comment ||--o{ Liked : "Liked_Comment_ID"
    Content ||--o{ Liked : "Liked_Content_ID"
    Customer ||--o{ Liked : "Liked_User_ID"
    Customer ||--|{ Liked : "User_ID"
    Content ||--o{ Media : "Content_ID"
    Message ||--o{ Media : "Message_ID"
    Media ||--|{ Media_Variant : "Media_ID"
    Comment ||--o{ Mention : "Comment_ID"
    Content ||--o{ Mention : "Content_ID"
    Customer ||--|{ Mention : "Mentioned_User_ID"
    Message ||--o{ Mention : "Message_ID"
    Conversation ||--o{ Message : "Conversation_ID"
    Customer ||--|{ Message : "Recipient_User_ID"
    Customer ||--o{ Message : "Sender_User_ID"
    Location ||--o{ Message : "Location_ID"
    Content ||--o{ Notification : "Related_Content_ID"
    Customer ||--o{ Notification : "Related_User_ID"
    Customer ||--|{ Notification : "User_ID"
    Message ||--o{ Notification : "Related_Message_ID"
    Content ||--o{ Poll : "Content_ID"
    Customer ||--|{ Poll : "User_ID"
    Poll ||--|{ Poll_Option : "Poll_ID"
    Customer ||--|{ Poll_Vote : "User_ID"
    Poll ||--|{ Poll_Vote : "Poll_ID"
    Poll_Option ||--|{ Poll_Vote : "Option_ID"
    Algorithm ||--|{ Recommendation_Content : "Algorithm_ID"
    Content ||--|{ Recommendation_Content : "Recommendation_Content_ID"
    Customer ||--|{ Recommendation_Content : "User_ID"
    Algorithm ||--|{ Recommendation_User : "Algorithm_ID"
    Customer ||--|{ Recommendation_User : "Recommendation_User_ID"
    Customer ||--|{ Recommendation_User : "User_ID"
    Comment ||--o{ Report : "Related_Comment_ID"
    Content ||--o{ Report : "Related_Content_ID"
    Customer ||--o{ Report : "Related_User_ID"
    Customer ||--|{ Report : "Reporter_User_ID"
    Hashtag ||--o{ Report : "Related_Hashtag_ID"
    Message ||--o{ Report : "Related_Message_ID"
    Report_Type ||--|{ Report : "Report_Type_ID"
    Customer ||--o{ Request : "Receiver_User_ID"
    Customer ||--o{ Request : "Sender_User_ID"
    Customer ||--|{ Settings : "User_ID"
    Language ||--|{ Settings : "Selected_Language_ID"
    Location ||--o{ Settings : "Selected_Location_ID"
    Customer ||--|{ Story : "User_ID"
    Customer ||--|{ Story_View : "Viewer_ID"
    Story ||--|{ Story_View : "Story_ID"
    Customer ||--|{ User_Logs : "User_ID"
    Location ||--|{ User_Logs : "Login_Location_ID"
    Content ||--|{ User_Timeline : "Content_ID"
    Customer ||--|{ User_Timeline : "Author_User_ID"
    Customer ||--|{ User_Timeline : "User_ID"
```
