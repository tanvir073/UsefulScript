
---- create [dbo].[dimDate] table 

CREATE TABLE [dbo].[dimDate](
	[DateKey] [INT] NOT NULL,
	[Date] [DATE] NOT NULL,
	[Day] [TINYINT] NOT NULL,
	[DaySuffix] [CHAR](2) NOT NULL,
	[Weekday] [TINYINT] NOT NULL,
	[WeekDayName] [VARCHAR](10) NOT NULL,
	[IsWeekend] [BIT] NOT NULL,
	[IsHoliday] [BIT] NOT NULL,
	[HolidayText] [VARCHAR](64) NULL,
	[DOWInMonth] [TINYINT] NOT NULL,
	[DayOfYear] [SMALLINT] NOT NULL,
	[WeekOfMonth] [TINYINT] NOT NULL,
	[WeekOfYear] [TINYINT] NOT NULL,
	[ISOWeekOfYear] [TINYINT] NOT NULL,
	[Month] [TINYINT] NOT NULL,
	[MonthName] [VARCHAR](10) NOT NULL,
	[Quarter] [TINYINT] NOT NULL,
	[QuarterName] [VARCHAR](6) NOT NULL,
	[Year] [INT] NOT NULL,
	[MMYYYY] [CHAR](6) NOT NULL,
	[MonthYear] [CHAR](7) NOT NULL,
	[FirstDayOfMonth] [DATE] NOT NULL,
	[LastDayOfMonth] [DATE] NOT NULL,
	[FirstDayOfQuarter] [DATE] NOT NULL,
	[LastDayOfQuarter] [DATE] NOT NULL,
	[FirstDayOfYear] [DATE] NOT NULL,
	[LastDayOfYear] [DATE] NOT NULL,
	[FirstDayOfNextMonth] [DATE] NOT NULL,
	[FirstDayOfNextYear] [DATE] NOT NULL,
 CONSTRAINT [PK_dimDate] PRIMARY KEY CLUSTERED 
(
	[Date] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO

--- create a function to get easterSunday

CREATE FUNCTION [dbo].[fn_easterSunday](@year SMALLINT)
RETURNS DATE
WITH SCHEMABINDING
AS

--- Calculates the date of easter sunday for a given year, using
--- the Meeus-Jones-Butcher algorithm.
---
--- Source: http://en.wikipedia.org/wiki/Computus

BEGIN;

    --- Variables used:
    DECLARE @a TINYINT, @b TINYINT, @c TINYINT,
            @d TINYINT, @e TINYINT, @f TINYINT,
            @g TINYINT, @h TINYINT, @i TINYINT,
            @k TINYINT, @l TINYINT, @m TINYINT,
            @date DATE;

    --- Calculation steps:
    SELECT @a=@year%19, @b=FLOOR(1.0*@year/100), @c=@year%100;
    SELECT @d=FLOOR(1.0*@b/4), @e=@b%4, @f=FLOOR((8.0+@b)/25);
    SELECT @g=FLOOR((1.0+@b-@f)/3);
    SELECT @h=(19*@a+@b-@d-@g+15)%30, @i=FLOOR(1.0*@c/4), @k=@year%4;
    SELECT @l=(32.0+2*@e+2*@i-@h-@k)%7;
    SELECT @m=FLOOR((1.0*@a+11*@h+22*@l)/451);
    SELECT @date=
        DATEADD(dd, (@h+@l-7*@m+114)%31,
            DATEADD(mm, FLOOR((1.0*@h+@l-7*@m+114)/31)-1,
                DATEADD(yy, @year-2000, {D '2000-01-01'})
            )
        );

    --- Return the output date:
    RETURN @date;

END;
GO


--- Database store procedure to insert data in dbo.dimDate table 

CREATE PROC dbo.LoaddimDate
    @StartDate DATE = '20000101', @NumberOfYears INT = 40
AS
BEGIN

		SET DATEFIRST 7;
		SET DATEFORMAT mdy;
		SET LANGUAGE Swedish --US_ENGLISH; -- Swedish

		DECLARE @CutoffDate DATE = DATEADD(YEAR, @NumberOfYears, @StartDate);


		--DROP TABLE #dim
		CREATE TABLE #dim
		(
		  [date]       DATE PRIMARY KEY, 
		  [day]        AS DATEPART(DAY,      [date]),
		  [month]      AS DATEPART(MONTH,    [date]),
		  FirstOfMonth AS CONVERT(DATE, DATEADD(MONTH, DATEDIFF(MONTH, 0, [date]), 0)),
		  [MonthName]  AS DATENAME(MONTH,    [date]),
		  [week]       AS DATEPART(WEEK,     [date]),
		  [ISOweek]    AS DATEPART(ISO_WEEK, [date]),
		  [DayOfWeek]  AS DATEPART(WEEKDAY,  [date]),
		  [quarter]    AS DATEPART(QUARTER,  [date]),
		  [year]       AS DATEPART(YEAR,     [date]),
		  FirstOfYear  AS CONVERT(DATE, DATEADD(YEAR,  DATEDIFF(YEAR,  0, [date]), 0)),
		  Style112     AS CONVERT(CHAR(8),   [date], 112),
		  Style101     AS CONVERT(CHAR(10),  [date], 101)
		);

		-- use the catalog views to generate as many rows as we need

		INSERT #dim([date]) 
		SELECT d
		FROM
		(
		  SELECT d = DATEADD(DAY, rn - 1, @StartDate)
		  FROM 
		  (
			SELECT TOP (DATEDIFF(DAY, @StartDate, @CutoffDate)) 
			  rn = ROW_NUMBER() OVER (ORDER BY s1.[object_id])
			FROM sys.all_objects AS s1
			CROSS JOIN sys.all_objects AS s2
			-- on my system this would support > 5 million days
			ORDER BY s1.[object_id]
		  ) AS x
		) AS y;

		TRUNCATE TABLE dbo.dimDate

		INSERT INTO dbo.dimDate
		(
			DateKey
			,Date
			,Day
			,DaySuffix
			,Weekday
			,WeekDayName
			,IsWeekend
			,IsHoliday
			,HolidayText
			,DOWInMonth
			,DayOfYear
			,WeekOfMonth
			,WeekOfYear
			,ISOWeekOfYear
			,Month
			,MonthName
			,Quarter
			,QuarterName
			,Year
			,MMYYYY
			,MonthYear
			,FirstDayOfMonth
			,LastDayOfMonth
			,FirstDayOfQuarter
			,LastDayOfQuarter
			,FirstDayOfYear
			,LastDayOfYear
			,FirstDayOfNextMonth
			,FirstDayOfNextYear

		)

		SELECT
		  DateKey     = CONVERT(INT, Style112),
		  [Date]        = [date],
		  [Day]         = CONVERT(TINYINT, [day]),
		  DaySuffix     = CONVERT(CHAR(2), CASE WHEN [day] / 10 = 1 THEN 'th' ELSE 
						  CASE RIGHT([day], 1) WHEN '1' THEN 'st' WHEN '2' THEN 'nd' 
						  WHEN '3' THEN 'rd' ELSE 'th' END END),
		  [Weekday]     = CONVERT(TINYINT, [DayOfWeek]),
		  [WeekDayName] = STUFF(CONVERT(VARCHAR(10), DATENAME(WEEKDAY, [date])), 1, 1, UPPER(LEFT(CONVERT(VARCHAR(10), DATENAME(WEEKDAY, [date])),1))) ,
		  [IsWeekend]   = CONVERT(BIT, CASE WHEN [DayOfWeek] IN (1,7) THEN 1 ELSE 0 END),
		  [IsHoliday]   = CONVERT(BIT, 0),
		  HolidayText   = CONVERT(VARCHAR(64), NULL),
		  [DOWInMonth]  = CONVERT(TINYINT, ROW_NUMBER() OVER 
						  (PARTITION BY FirstOfMonth, [DayOfWeek] ORDER BY [date])),
		  [DayOfYear]   = CONVERT(SMALLINT, DATEPART(DAYOFYEAR, [date])),
		  WeekOfMonth   = CONVERT(TINYINT, DENSE_RANK() OVER 
						  (PARTITION BY [year], [month] ORDER BY [week])),
		  WeekOfYear    = CONVERT(TINYINT, [week]),
		  ISOWeekOfYear = CONVERT(TINYINT, ISOWeek),
		  [Month]       = CONVERT(TINYINT, [month]),
		  [MonthName]   = STUFF(CONVERT(VARCHAR(10), [MonthName]), 1, 1, UPPER(LEFT(CONVERT(VARCHAR(10), [MonthName]),1))) ,
		  [QuarterNo]     = CONVERT(TINYINT, [quarter]),
		  QuarterName   = CONVERT(VARCHAR(6), CASE [quarter] WHEN 1 THEN 'First' 
						  WHEN 2 THEN 'Second' WHEN 3 THEN 'Third' WHEN 4 THEN 'Fourth' END),
		  [Year]        = [year],
		  MMYYYY        = CONVERT(CHAR(6), LEFT(Style101, 2)    + LEFT(Style112, 4)),
		  MonthYear     = CONVERT(CHAR(7), LEFT(STUFF([MonthName], 1, 1, UPPER(LEFT([MonthName],1))) , 3) + LEFT(Style112, 4)),
		  FirstDayOfMonth     = FirstOfMonth,
		  LastDayOfMonth      = MAX([date]) OVER (PARTITION BY [year], [month]),
		  FirstDayOfQuarter   = MIN([date]) OVER (PARTITION BY [year], [quarter]),
		  LastDayOfQuarter    = MAX([date]) OVER (PARTITION BY [year], [quarter]),
		  FirstDayOfYear      = FirstOfYear,
		  LastDayOfYear       = MAX([date]) OVER (PARTITION BY [year]),
		  FirstDayOfNextMonth = DATEADD(MONTH, 1, FirstOfMonth),
		  FirstDayOfNextYear  = DATEADD(YEAR,  1, FirstOfYear)
		FROM #dim
		ORDER BY DateKey
		OPTION (MAXDOP 1);

		DECLARE @yeardate DATE;
 
		DECLARE yearList CURSOR
		FOR SELECT Date AS [date]
				FROM dbo.dimDate
				WHERE DayOfYear=1;
 
		OPEN yearList;
 
		FETCH NEXT FROM yearList INTO @yeardate;
 
		WHILE @@FETCH_STATUS = 0
			BEGIN
				PRINT @yeardate
				;WITH dates ([date], observance)
				AS (
					SELECT @yeardate AS [date], CAST(NULL AS varchar(100)) AS observance
					UNION ALL
					SELECT d.[date], CAST((CASE
						WHEN fn.[month]=1 AND fn.[day]=1 THEN 'New year''s day'
						WHEN fn.[month]=1 AND fn.[day]=5 THEN 'Twelfth night (Trettondagsafton)'
						WHEN fn.[month]=1 AND fn.[day]=6 THEN 'Twelfth day (Trettondagen)'
						WHEN fn.[month]=6 AND fn.[day]=6 THEN 'National day'
						WHEN d.[date]=DATEADD(dd, -2, easter.[date]) THEN 'Good friday'
						WHEN d.[date]=DATEADD(dd, -1, easter.[date]) THEN 'Holy saturday (Påskafton)'
						WHEN d.[date]=easter.[date] THEN 'Easter'
						WHEN d.[date]=DATEADD(dd, 1, easter.[date]) THEN 'Day after easter (Annandag påsk)'
						WHEN d.[date]=DATEADD(dd, -3, DATEADD(ww, 6, easter.[date])) THEN 'Ascension day'
						WHEN fn.[month]=5 AND fn.[day]=1 THEN 'May day'
						--- Friday between june 19 and 25
						WHEN fn.[month]=6 AND fn.[day]>=19 AND fn.[day]<=25 AND fn.wkday=5 THEN 'Midsummer''s eve'
						--- Saturday between june 20 and 26
						WHEN fn.[month]=6 AND fn.[day]>=20 AND fn.[day]<=26 AND fn.wkday=6 THEN 'Midsummer''s day'
						--- Friday between october 30 and november 5
						WHEN (fn.[month]=10 AND fn.[day]>=30  OR
							fn.[month]=11 AND fn.[day]<=5) AND fn.wkday=5 THEN 'All saints'' eve (Allhelgonaafton)'
						--- Saturday between october 31 and november 6
						WHEN (fn.[month]=10 AND fn.[day]=31 OR
							fn.[month]=11 AND fn.[day]<=6) AND fn.wkday=6 THEN 'All saints'' day (Allhelgonadagen)'
						WHEN fn.[month]=12 AND fn.[day]=24 THEN 'Christmas eve'
						WHEN fn.[month]=12 AND fn.[day]=25 THEN 'Christmas day'
						WHEN fn.[month]=12 AND fn.[day]=26 THEN 'Boxing day'
						--- Regular saturdays and sundays
						END) AS varchar(100)) AS observance
					FROM dates
					CROSS APPLY (
						SELECT DATEADD(dd, 1, [date]) AS [date]
						) AS d
					CROSS APPLY (
						SELECT DATEPART(dd, d.[date]) AS [day],
							   DATEPART(mm, d.[date]) AS [month],
							   --- DATEFIRST-neutral day of week; 1=monday..7=sunday:
							   1+(DATEPART(dw, d.[date])+@@DATEFIRST-2)%7 AS [wkday]
						) AS fn
					CROSS APPLY (
						SELECT dbo.fn_easterSunday(DATEPART(yy, @yeardate)) AS [date]
						) AS easter
					WHERE d.[date]<DATEADD(yy, 1, @yeardate))

				UPDATE dbo.dimDate
				SET IsHoliday=CASE WHEN h.observance IS NOT NULL THEN 1 ELSE 0 END
				,HolidayText=H.observance
				FROM dates H
				WHERE dbo.dimDate.Date=H.date
				OPTION (MAXRECURSION 366);

				FETCH NEXT FROM yearList INTO @yeardate;
			END;
 
		CLOSE yearList;
 
		DEALLOCATE yearList;

END
GO
GO


---- Create a function that will calculate ISO week year based on ISO week first date 

CREATE FUNCTION dbo.[fn_GetISOWeekYear] (@firstDayOfISOWeek [date]) RETURNS int
AS
BEGIN
	DECLARE @ISOWeekYear int
	
	SET @ISOWeekYear= CASE WHEN DATEPART(ISO_WEEK,@firstDayOfISOWeek)>=52 AND DATEPART(MONTH,@firstDayOfISOWeek)=1 THEN YEAR(@firstDayOfISOWeek)-1
						  WHEN DATEPART(ISO_WEEK,@firstDayOfISOWeek)=1 AND DATEPART(MONTH,@firstDayOfISOWeek)=12 THEN YEAR(@firstDayOfISOWeek)+1
						  ELSE YEAR(@firstDayOfISOWeek)
					  END

	RETURN @ISOWeekYear
END
GO

---- A database view for date dimension by adding some more columns depending on current date

CREATE VIEW dbo.v_dimDate AS WITH DT AS
 (
	SELECT *,
	(
		CASE DATEPART(ISO_WEEK, A.Date) 
			WHEN DATEPART(ISO_WEEK, DATEADD(DAY,-6,A.Date)) THEN DATEADD(DAY,-6,A.Date)
			WHEN DATEPART(ISO_WEEK, DATEADD(DAY,-5,A.Date)) THEN DATEADD(DAY,-5,A.Date)
			WHEN DATEPART(ISO_WEEK, DATEADD(DAY,-4,A.Date)) THEN DATEADD(DAY,-4,A.Date)
			WHEN DATEPART(ISO_WEEK, DATEADD(DAY,-3,A.Date)) THEN DATEADD(DAY,-3,A.Date)
			WHEN DATEPART(ISO_WEEK, DATEADD(DAY,-2,A.Date)) THEN DATEADD(DAY,-2,A.Date)
			WHEN DATEPART(ISO_WEEK, DATEADD(DAY,-1,A.Date)) THEN DATEADD(DAY,-1,A.Date)
			ELSE DATEADD(DAY,0,A.Date)
		END
	) FirstDayOfISOWeek
 ,DENSE_RANK() OVER(ORDER BY CAST(CAST(DATEPART(YEAR, DATEADD(d, - (DATEPART(WEEKDAY, Date) + 5) % 7 + 3, Date)) AS NVARCHAR) + RIGHT('0' + (CAST(DATEPART(ISO_WEEK, Date) AS NVARCHAR)), 2) AS INT) ) AS IsoweekYear
	FROM dbo.dimDate A
	)
	SELECT 
 A.Date,
	 CAST(A.Date AS DATETIME) AS [Date long],
	 A.DateKey,
	 DATEPART(DAY,A.Date) AS [Day in month],
 A.Weekday AS [Day in week],
 A.DayOfYear AS [Day in year],
	 NULL AS [Daylight Savings],
	 DATEPART(DAY,EOMONTH(A.Date)) AS [Days in month],
	 NULL AS [Holidays],
	 ROW_NUMBER() OVER(ORDER BY A.DateKey) AS [Index],
	 CAST(1-CAST(A.IsWeekend AS INT) AS BIT) AS [Is Workday],
	 A.MonthName AS [Month],
	 CASE DATEDIFF(MONTH,GETDATE(),A.Date)
	 WHEN 0 THEN 'this month'
		WHEN -1 THEN 'last month'
		ELSE LEFT(A.MonthYear,3)+'-'+RIGHT(A.MonthYear,4)
	 END AS [Month - Last Month],
	 DATEDIFF(MONTH,GETDATE(),A.Date) AS [Month - Last Month - Sort order],
	 A.Month AS [Month Number],
	 LEFT(A.MonthYear,3) AS [Month Short],
	 SUM(1-A.IsWeekend) OVER(PARTITION BY A.Year,A.Month) AS [No. Workdays],
	 DATEDIFF(DAY,GETDATE(),A.Date) AS [Offset Date],
	 DATEDIFF(YEAR,GETDATE(),A.Date) AS [Offset Year],
	 DATEDIFF(MONTH,GETDATE(),A.Date) AS [Offset Month],
	 DATEDIFF(QUARTER,GETDATE(),A.Date) AS [Offset Quarter],
	 A.IsoweekYear-B.IsoweekYear AS [Offset Week],
 A.Quarter,
	 'Q'+CAST(A.Quarter AS NVARCHAR(1)) AS [Quarter - Name],
	 A.ISOWeekOfYear AS [WeekNumber],
	 CASE A.IsoweekYear-B.IsoweekYear
	 WHEN 0 THEN 'this week'
		WHEN -1 THEN 'last week'
	 ELSE
			CASE WHEN (A.ISOWeekOfYear>=52 AND A.[Month]=1) OR (A.ISOWeekOfYear=1 AND A.[Month]=12) THEN CAST(A.ISOWeekOfYear AS CHAR(2))+CHAR(160)
				 ELSE CAST(A.ISOWeekOfYear AS CHAR(2))
		 END
		END AS [Week - LW],
	 CASE WHEN A.Year=B.Year and A.IsoweekYear-B.IsoweekYear=0 THEN 'this week'
			WHEN A.Year=B.Year and A.IsoweekYear-B.IsoweekYear=-1 THEN 'last week'
		ELSE CAST(A.ISOWeekOfYear AS NVARCHAR(2))+'-'+CAST(dbo.[fn_GetISOWeekYear](A.FirstDayOfISOWeek) AS NVARCHAR(4))
	 END AS [Week-Year - LW],
	 CAST(A.ISOWeekOfYear AS NVARCHAR(2))+'-'+CAST(dbo.[fn_GetISOWeekYear](A.FirstDayOfISOWeek) AS NVARCHAR(4)) AS [Week-Year],
	 DENSE_RANK() OVER(ORDER BY dbo.[fn_GetISOWeekYear](A.FirstDayOfISOWeek),A.ISOWeekOfYear) AS [Week-Year sort order],
	 A.FirstDayOfISOWeek,
	 A.WeekDayName AS [Weekday],
	 LEFT(A.WeekDayName,3) AS [Weekday Short],
	 A.Year,
	 RIGHT(A.MonthYear,4)+'-'+LEFT(A.MonthYear,3) AS [Year-monthshort],
	 RIGHT(A.MonthYear,2)+'-'+LEFT(A.MonthYear,3) AS YearMonth,
	 DENSE_RANK() OVER(ORDER BY A.Year,A.Month) AS [Month-Year-Sort order],
	 RIGHT(A.MonthYear,4)+'Q'+CAST(A.Quarter AS NVARCHAR(1)) AS YearQuarter,

	 CASE	 WHEN (A.ISOWeekOfYear>=52 AND A.[Month]=1) OR (A.ISOWeekOfYear=1 AND A.[Month]=12) THEN CAST(A.ISOWeekOfYear AS NVARCHAR(2))+CHAR(160)
			 ELSE CAST(A.ISOWeekOfYear AS NVARCHAR(2))
	 END AS [Week],
	 CASE	 WHEN (A.ISOWeekOfYear>=52 AND A.[Month]=1) THEN 52
			 WHEN (A.ISOWeekOfYear=1 AND A.[Month]=12) THEN 54
			 ELSE A.ISOWeekOfYear
	 END AS WeekSort,
	 CAST(dbo.[fn_GetISOWeekYear](A.FirstDayOfISOWeek) AS NVARCHAR(4))+'-'+RIGHT('0'+CAST(A.ISOWeekOfYear AS NVARCHAR(2)),2) AS [Year-Week]
FROM DT A
LEFT JOIN
DT B
ON B.Date=CAST(GETDATE() AS DATE);
GO

