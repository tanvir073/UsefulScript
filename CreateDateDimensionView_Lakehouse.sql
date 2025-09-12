
--- This script needs to run in SQL endpoint
-- create a function to get ISO week year, this is needed as sometime iso week overlap two years

CREATE FUNCTION [dbo].[fn_GetISOWeekYear] (@firstDayOfISOWeek DATE)
RETURNS TABLE 
AS	
	
	RETURN SELECT CASE WHEN DATEPART(ISO_WEEK,@firstDayOfISOWeek)>=52 AND DATEPART(MONTH,@firstDayOfISOWeek)=1 THEN YEAR(@firstDayOfISOWeek)-1
						  WHEN DATEPART(ISO_WEEK,@firstDayOfISOWeek)=1 AND DATEPART(MONTH,@firstDayOfISOWeek)=12 THEN YEAR(@firstDayOfISOWeek)+1
						  ELSE YEAR(@firstDayOfISOWeek)
					  END AS ISOWeekYear


GO

-- create a view by adding additional column depanding on today's date like offset Date, week, month, year etc

CREATE VIEW [Finance_Prod_Scandi_Curated].[v_dimDate] AS 

WITH DT AS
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
	FROM dbo.Prod_SE_Staging_dimDate A
	INNER JOIN
	Finance_Prod_Scandi_Curated.v_PeriodFilter F
	ON A.Year BETWEEN F.YearStart AND F.YearEnd
	)
	SELECT 
 A.Date,
	 CAST(A.Date AS DATETIME) AS [Date long],
	 A.DateKey,
	 DATEPART(DAY,A.Date) AS [Day in month],
 A.Day AS [Day in week],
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
	 A.ISOWeekOfYear AS [Week],
	 CASE A.IsoweekYear-B.IsoweekYear
	 WHEN 0 THEN 'this week'
		WHEN -1 THEN 'last week'
		ELSE CAST(A.ISOWeekOfYear AS NVARCHAR(128))
	 END AS [Week - LW],
	 CAST(A.ISOWeekOfYear AS NVARCHAR(2))+'-'+CAST(IsoWY.ISOWeekYear AS NVARCHAR(4)) AS [Week-Year],
	 DENSE_RANK() OVER(ORDER BY IsoWY.ISOWeekYear,A.ISOWeekOfYear) AS [Week-Year sort order],
	 A.WeekDayName AS [Weekday],
	 LEFT(A.WeekDayName,3) AS [Weekday Short],
	 A.Year,
	 RIGHT(A.MonthYear,4)+'-'+LEFT(A.MonthYear,3) AS [Year-monthshort],
	 LEFT(A.MonthYear,3)+'-'+RIGHT(A.MonthYear,2) AS YearMonth,
	 DENSE_RANK() OVER(ORDER BY A.Year,A.Month) AS [Month-Year-Sort order],
	 RIGHT(A.MonthYear,4)+'Q'+CAST(A.Quarter AS NVARCHAR(1)) AS YearQuarter,

	 CASE	 WHEN (A.ISOWeekOfYear>=52 AND A.[Month]=1) OR (A.ISOWeekOfYear=1 AND A.[Month]=12) THEN CAST(A.ISOWeekOfYear AS CHAR(2))+' '
			 ELSE CAST(A.ISOWeekOfYear AS CHAR(2))
	 END AS WeekText,
	 CASE	 WHEN (A.ISOWeekOfYear>=52 AND A.[Month]=1) THEN 52
			 WHEN (A.ISOWeekOfYear=1 AND A.[Month]=12) THEN 54
			 ELSE A.ISOWeekOfYear
	 END AS WeekSort,
	 
	 CAST(CASE WHEN DATEDIFF(MONTH,GETDATE(),A.Date)<0 THEN 1 ELSE 0 END AS BIT) AS IsPreviousMonth
	 ,A.Year*100+A.Month AS YearMonthNo
	 ,A.Year*100+A.ISOWeekOfYear AS YearWeek,
	 CAST(IsoWY.ISOWeekYear AS NVARCHAR(4))+'-'+RIGHT('0'+CAST(A.ISOWeekOfYear AS NVARCHAR(2)),2) AS [Year-Week]
FROM DT A
LEFT JOIN
DT B
ON B.Date=CAST(GETDATE() AS DATE)
OUTER APPLY [dbo].[fn_GetISOWeekYear](A.FirstDayOfISOWeek) IsoWY;

GO


