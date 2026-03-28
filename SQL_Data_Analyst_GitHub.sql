
-- SQL Data Analyst Portfolio Project --

SELECT *
FROM gold.dim_Customers;

SELECT *
FROM gold.dim_products;

SELECT *
FROM gold.Fact_sales;

-- Delete the Non sense Tables
Drop TABLE gold.dim_customers;
Drop TABLE gold.dim_products;
Drop TABLE gold.fact_sales;

-- Change the Place from dbo. to gold. Schema
ALTER SCHEMA gold Transfer dbo.dim_Customers;
ALTER SCHEMA gold Transfer dbo.fact_sales;


--1) Changes over Time Analysis: 'Analyze how a measure evolves over time & Helps track trends and identify seosonality in your Data.'
-- Total_Sales per Day
SELECT order_date, SUM(sales_amount) AS Total_Sales
From gold.fact_sales
WHERE order_date IS NOT NULL
Group BY order_date
ORDER By order_date;

-- Total_Sales Per Year
SELECT YEAR(order_date) AS Order_Year, SUM(sales_amount) AS Total_Sales
FROM gold.fact_sales
WHERE order_date IS NOT NULL 
Group BY YEAR(order_date)
ORDER BY Year_date;

-- Total_Sales Per Year + Total_Customers + Total_Quantity
SELECT Year(order_date) AS Order_Year, SUM(sales_amount) AS Total_Sales,
Count(DISTINCT Customer_Key) AS Total_Customers, 
SUM(quantity) AS Total_Quantity
From gold.fact_sales 
WHERE order_date IS NOT NULL
Group By Year(order_date)
ORDER By Order_Year;

-- Total_Sales Per Year + Month with SUBSTRING()
Select SUBSTRING(cast(order_date AS Varchar(50)), 1, 7) AS Order_Year, 
Sum(sales_amount) AS Total_Sales, COUNT(Distinct Customer_Key) AS Total_Customers,
Sum(quantity) As Total_Quantity
From gold.Fact_sales
Where order_date IS NOT NULL
Group BY SUBSTRING(cast(order_date AS Varchar(50)), 1, 7)
Order By Order_Year;

-- Total_Sales Per Year + Month with TRY_CONVERT() 
Select TRY_CONVERT(varchar(7), order_date, 126) AS Order_Year, 
Sum(sales_amount) AS Total_Sales, COUNT(Distinct Customer_Key) AS Total_Customers,
Sum(quantity) As Total_Quantity
From gold.Fact_sales
Where order_date IS NOT NULL
Group BY TRY_CONVERT(varchar(7), order_date, 126)
Order By TRY_CONVERT(varchar(7), order_date, 126);

--2) Cumulative Analysis: 'Aggregate the Data progressively over time & Helps to understand whether our business is Growing or Declining.'
-- Calculate the Total_Sales Per Month (Cumulative Analysis)
-- and the Running_Total of Sales over Time
with Total_Sales_cte AS (
    Select SUBSTRING(cast(order_date AS Varchar(50)), 1, 7) AS Order_Month,
    Sum(sales_amount) As Total_Sales, 
    Avg(sales_amount) AS Moving_Average
    From gold.fact_sales
    Where order_date IS NOT NULL
    Group BY SUBSTRING(cast(order_date AS Varchar(50)), 1, 7)
)
Select Order_Month, Total_Sales, SUM(Total_Sales) Over(Order By Order_Month) AS Running_Total,
Avg(Moving_Average) Over(Order By Order_Month) AS Running_Avg
From Total_Sales_cte;

-- As Year + AVG
with Total_Sales_cte AS (
    Select Year(order_date) AS Order_Year,
    Sum(sales_amount) As Total_Sales, 
    Avg(sales_amount) AS Moving_Average
    From gold.fact_sales
    Where order_date IS NOT NULL
    Group BY Year(order_date)
)
Select Order_Year, Total_Sales, SUM(Total_Sales) Over(Order By Order_Year) AS Running_Total,
Avg(Moving_Average) Over(Order By Order_Year) AS Running_Avg
From Total_Sales_cte;

--3) Performance Analysis: 'Comparing the Current Value to a Target Value & Helps measure Sucess and Compare Performance.'
/* Analyze the 'yearly performance of Product' by Comparing 
their Sales to both the 'average Sales performance of the Product' and the 'Previous year's Sales' */
-- Year-over-Year Analysis (YoY Analysis)
With yearly_Performance AS (
--/ yearly performance of Product /--
    Select YEAR(f.order_date) AS Order_Year, p.Product_name, SUM(f.sales_amount) AS Current_Sales
    From gold.fact_sales f 
    Left Join gold.dim_products p 
    ON p.product_key = f.product_key
    Where order_date IS NOT NULL 
    Group By YEAR(order_date), p.Product_name
)
Select Order_Year, Product_name, Current_Sales,
--/ Average Sales performance of the Product /--
Avg(Current_Sales) Over(Partition By Product_name) AS Avg_Sales,
--/ Comparing Yearly Performance & Avg Sales Performance of the Product /--
Current_Sales - Avg(Current_Sales) Over(Partition By Product_name) AS diff_Avg,
Case When Current_Sales - Avg(Current_Sales) Over(Partition By Product_name) > 0 Then 'Above Avg'
    When Current_Sales - Avg(Current_Sales) Over(Partition By Product_name) <0 Then 'Below Avg'
    Else 'Avg' 
END Avg_Change,
--/ Previous year's Sales /--
LAG(Current_Sales) over(Partition By Product_name order by Order_Year) AS py_sales,
Current_Sales - LAG(Current_Sales) over(Partition By Product_name order by Order_Year) AS diff_py,
--/ Comparing Yearly Performance & Previous year's Sales of the Product /--
Case When Current_Sales - LAG(Current_Sales) Over(Partition By Product_name Order By Order_Year) > 0 Then 'Increase'
     When Current_Sales - LAG(Current_Sales) Over(Partition By Product_name Order By Order_Year) < 0 Then 'Decrease'
     Else 'No Change'
END py_Change
From yearly_Performance
Order BY Product_name;

-- + Month-over-Month Analysis (MoM Analysis) + --
With Monthly_Performance AS (

    Select Month(f.order_date) AS Order_Month, p.Product_name, Sum(f.sales_amount) AS Current_Sales
    From gold.fact_sales f 
    Left Join gold.dim_products p
    ON f.product_key = p.product_key
    Where order_date IS NOT NULL
    Group By p.Product_name, Month(order_date)
)
Select Order_Month, Product_name, Current_Sales,
Avg(Current_Sales) Over(Partition By Product_name) AS Avg_Sales,
Current_Sales - Avg(Current_Sales) over(Partition By Product_name) AS avg_diff,
Case When Current_Sales - Avg(Current_Sales) over(Partition By Product_name) > 0 Then 'Above AVG'
     When Current_Sales - Avg(Current_Sales) over(Partition By Product_name) < 0 Then 'Below AVG'
     Else 'AVG'
END Avg_Change,
LAG(Current_Sales) over(Partition BY Product_name Order BY Order_Month) AS py_sales,
Current_Sales - LAG(Current_Sales) over(Partition BY Product_name Order BY Order_Month) AS py_diff,
Case When Current_Sales - LAG(Current_Sales) over(Partition BY Product_name Order BY Order_Month) > 0 Then 'Increase'
     When Current_Sales - LAG(Current_Sales) over(Partition BY Product_name Order BY Order_Month) < 0 Then 'Decrease'
     Else 'NO Change'
END py_Change
From Monthly_Performance;

--4) Part-to-Whole Analysis: 'Analyze how an individual part is Performing compared overall, allowing us to understand which
--   Category has the greatest impact on the business.'
-- Which Categories contribute the most to overall Sales 
With Category_Sales AS (

    Select p.category, SUM(f.sales_amount) AS Total_Sales
    From gold.fact_sales f
    Left Join gold.dim_products p
    ON f.product_key = p.product_key
    Group By p.category
)
Select category, Total_Sales, SUM(Total_Sales) Over() AS Overall_Total,
CONCAT(ROUND((CAST(Total_Sales AS Float)/SUM(Total_Sales) Over())*100, 2), '%') AS Overall_Total_Percentage
From Category_Sales
Order By Total_Sales DESC;

--5) Data Segmentation: 'Group the Data based on a Specific Range & Helps understand the Correlation between 2 Measures.'
/* Segment Products into Cost ranges and Count how many Products fall into each Segment */
With Cost_Range_cte AS (
    Select product_key, Product_name, Cost,
    Case When Cost < 100 Then 'Below 100'
         When Cost Between 100 and 500 Then '100-500'
         When Cost Between 500 and 1000 Then '500-1000'
         Else 'Above 1000'
    END Cost_Range
    From gold.dim_products
)
Select Cost_Range, Count(product_key) AS Count_Product
From Cost_Range_cte
Group By Cost_Range
Order By Count_Product DESC;

/* Group Customers into 3 Segments based on their Spending behavior :
    - VIP : Customers with at least 12 Months of history and Spending more than 5000$
    - Regular : Customers with at least 12 Months of history but Spending 5000$ or less
    - New : Customers with a lifespan less than 12 Months */
With Spending_CTE AS (

    Select c.Customer_Key, SUM(f.sales_amount) AS Spending, 
    MIN(order_date) AS first_date, 
    MAX(order_date) AS last_date,
    DATEDIFF(Month, MIN(order_date), MAX(order_date)) AS Lifespan
    From gold.dim_Customers c 
    Join gold.fact_sales f 
    ON f.Customer_Key = c.Customer_Key
    Group BY c.Customer_Key
), Cases_Sprending AS (
    Select Customer_Key, Spending, last_date, Lifespan,
    Case When Lifespan >= 12 AND Spending > 5000 Then 'VIP'
         When Lifespan >= 12 AND Spending <= 5000 Then 'Regular'
         Else 'New'
    END segment_change
    From Spending_CTE
)
Select Segment_Change, Count(Customer_Key) AS Total_Segment_Count
From Cases_Sprending
Group BY segment_change
Order BY Total_Segment_Count DESC;

--7) Reporting: 'Customer Report'
/*
--------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------
Purpose:
- This report Consolidates Key Customer metrics and behaviors

Highlights:
1- Gahters essential fields such as names, ages and transaction details.
2- Segments Customers into Categories (VIP, Regular, New) and age groups.
3- Aggregates Customers_level metrics: Total_Orders - Total_Sales - Total_Quantity_Purchased - Total_Products - Lifespan (in Months)
4- Calculates Valuable KPIs : 
        - Recency (Months Since last Order)
        - Average Order Value
        - Avg. Monthly Spend
--------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------
*/
--+ 1) Base Query : Retrieves core Columns from Table
With Base_Query AS (

    Select f.order_number, f.product_key, f.order_date, f.sales_amount, f.quantity, c.Customer_Key,
    c.customer_number, concat(c.first_name, ' ', c.last_name) AS Customer_Name, DATEDIFF(year, c.birthdate, Getdate()) AS Age
    From gold.fact_sales f 
    Left Join gold.dim_Customers c 
    ON f.Customer_Key = c.Customer_Key
    Where f.order_date IS NOT NULL
)
Select *
From Base_Query;

--+ 3) Aggregates Customers_level metrics: Total_Orders - Total_Sales - Total_Quantity_Purchased - Total_Products - Lifespan (in Months)
Create OR ALTER View gold.Report_Customers AS  -- IN THE END --

With Base_Query AS (

    Select f.order_number, f.product_key, f.order_date, f.sales_amount, f.quantity, c.Customer_Key,
    c.customer_number, CONCAT(c.first_name, ' ', c.last_name) AS Customer_Name, DATEDIFF(year, c.birthdate, Getdate()) AS Age
    From gold.fact_sales f 
    Left Join gold.dim_Customers c 
    ON f.Customer_Key = c.Customer_Key
    Where f.order_date IS NOT NULL
), customer_aggregation AS (

    Select Customer_Key, customer_number, Customer_Name, Age ,
    COUNT(Distinct order_number) As Total_Orders,
    SUM(sales_amount) AS Total_Sales,
    SUM(quantity) AS Total_Quantity,
    COUNT(Distinct product_key) AS Total_Products,
    MAX(order_date) AS last_order_date,
    DATEDIFF(Month, MIN(order_date), MAX(order_date)) As Lifespan
    From Base_Query
    Group By 
    Customer_Key, customer_number, Customer_Name, Age
)
--+ 2) Segments Customers into Categories (VIP, Regular, New) and age groups.
Select Customer_Key, Customer_number, Customer_Name, Lifespan, Last_Order_Date, Age, 
Case When age < 20 Then 'Under 20'
     When age Between 20 and 29 Then '20-29'
     When age Between 30 and 39 Then '30-39'
     When age Between 40 and 49 Then '40-49'
     Else '50 & Above'
END Age_Group, 
Case When Lifespan >= 12 AND Total_Sales >5000 Then 'VIP'
     When Lifespan >= 12 AND Total_Sales <= 5000 Then 'Regular'
     Else 'New'
END Customer_Segment, 
/* 4)- Calculates Valuable KPIs : 
        - Recency (Months Since last Order)
        - Average Order Value
        - Avg. Monthly Spend
*/
DATEDIFF(Month, last_order_date, Getdate()) AS Recency, Total_Orders, Total_Sales, Total_Quantity, Total_Products,
Case When Total_Sales = 0 Then 0 
     Else Total_Sales / Total_Orders
END Avg_Order_Value,
Case When lifespan = 0 Then Total_Sales 
     Else Total_Sales/lifespan
END Avg_Monthly_Spend
From customer_aggregation;



-- Repeat : Reporting

Create OR ALTER View gold.Report_Customers_Wiederholung AS

With essential_CTE AS (

    Select c.Customer_Key, f.product_key, c.customer_number, f.order_number, c.first_name, c.last_name, c.birthdate, 
    f.sales_amount, f.order_date, f.quantity
    From gold.fact_sales f 
    Left Join gold.dim_Customers c 
    ON f.Customer_Key = c.Customer_Key
    Group By c.Customer_Key, f.product_key, f.order_date, c.first_name, c.last_name, c.birthdate, f.quantity, f.order_number, c.customer_number,
    sales_amount, quantity
), Customers_level AS (
    Select Customer_Key, customer_number,CONCAT(first_name, ' ', last_name) AS Customer_Name, 
    DATEDIFF(year, birthdate, GETDATE()) AS Age, DATEDIFF(Month, MIN(order_date), MAX(order_date)) AS Lifespan, MAX(order_date) AS last_order_date,
    COUNT(Distinct order_number) AS Total_Orders, COUNT(Distinct product_key) AS Total_Products, SUM(sales_amount) AS Total_Sales, 
    SUM(quantity) AS Total_Quantity
    From essential_CTE
    Group By Customer_Key, customer_number, CONCAT(first_name, ' ', last_name), DATEDIFF(year, birthdate, GETDATE())
)
Select Customer_Key, Customer_number, Customer_Name, Age, 
Case When age < 20 Then 'Under 20'
     When age Between 20 AND 29 Then '20-29'
     When age Between 30 AND 39 Then '30-39'
     When age Between 40 AND 49 Then '40-49'
     Else '50 & Above'
END Age_Group,
Lifespan, 
Case When lifespan >= 12 AND Total_Sales > 5000 Then 'VIP'
     When Lifespan >= 12 AND Total_Sales <= 5000 Then 'Regular'
     Else 'New'
END Lifespan_Group,
Total_Orders, Total_Products, Total_Sales, Total_Quantity, DATEDIFF(Month, last_order_date, GETDATE()) AS Recency, 
Case When Total_Sales = 0 Then 0 
     Else Total_Sales/Total_Orders 
END AS Avg_Order_Value,
Case When lifespan = 0 Then Total_Sales 
     Else Total_Sales/lifespan 
END AS Avg_Monthly_Spend
From Customers_level;




---
Select Age_Group, SUM(Total_Sales) As Total_S , SUM(Total_Orders) As Total_O ,SUM(Total_Products) As Total_P
From gold.Report_Customers_Wiederholung
Group by Age_Group
Order by Total_S DESC;

--8) Reporting: 'Product Report'
/*
--------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------
Purpose:
- This report consolidates Key Product metrics and behaviors.

Highlights: 
1. Gathers essential fields such as product name, Category, Subcategory and Cost.
2. Segments Products by revenue to identify High-Performers, Mid-Range or Low-Performers.
3. Aggregates Product-level metrics:
    - Total Orders
    - Total Sales
    - Total Quantity Sold
    - Total Customers (Unique)
4. Calculates Valuable KPIs:
    - Recency (Months Since last Sales)
    - Avg. Order Revenue (AOR)
    - Avg. Monthly Revenue
--------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------
*/

--1. Gathers essential fields such as product name, Category, Subcategory and Cost.
Create OR ALTER View gold.Report_Products AS -- IN THE END --

With essential_CTE AS (

    Select p.product_key, p.Product_name, p.category, p.Subcategory, p.Cost, f.order_number, sales_amount, f.quantity, f.Customer_Key, f.order_date
    From gold.fact_sales f 
    Left Join gold.dim_products p 
    ON f.product_key = p.product_key
    Where order_date IS NOT NULL

--3. Aggregates Product-level metrics:
), Aggregates_CTE AS (
    Select product_key, Product_name, Category, Subcategory, Cost, MAX(order_date) AS last_order_date, DATEDIFF(Month, MIN(order_date), MAX(order_date)) AS Lifespan,
    COUNT(Distinct order_number) AS Total_Orders, SUM(sales_amount) AS Total_Sales, SUM(quantity) AS Total_Quantity, 
    COUNT(Distinct Customer_Key) AS Total_Customers
    From essential_CTE
    Group By product_key, Product_name, category, Subcategory, Cost

--2. Segments Products by revenue to identify High-Performers, Mid-Range or Low-Performers.
), Segments_CTE AS (

    Select Product_Key, Product_Name, Category, Subcategory, Cost, Lifespan, Last_Order_Date, Total_Orders, 
    Total_Sales, (Total_Sales - Cost) AS Profit,
    Case When (Total_Sales - Cost) >= 1000000 Then 'High-Profit'
        When (Total_Sales - Cost) Between 225155 AND 1000000 Then 'Mid-Profit'
        Else 'Low-Profit'
    END AS Profit_Change,
    Case When Total_Sales > 50000 Then 'High-Performers'
         When Total_Sales <=10000 Then 'Mid-Range'
         Else 'Low-Performers'
    END AS Segment_Products,
    Total_Quantity, Total_Customers, DATEDIFF(Month, last_order_date, GETDATE()) AS Recency,
    Case When Total_Sales = 0 Then 0 
         Else Total_Sales/Total_Orders 
    END AS Avg_Order_Revenue,
    Case When Lifespan = 0 Then Total_Sales
         Else Total_Sales/Lifespan
    END AS Avg_Monthly_Revenue
    From Aggregates_CTE
)
Select *
FROM Segments_CTE;
--------------------------------------------------------------------------------------------------------------


--------------------------------------------------------------------------------------------------------------
-- Repeat:
--1. Gathers essential fields such as product name, Category, Subcategory and Cost.
With essential_CTE AS (

    Select p.product_key, p.Product_name, p.category, p.Subcategory, p.Cost, f.order_number, sales_amount, f.quantity, f.Customer_Key, f.order_date
    From gold.fact_sales f 
    Left Join gold.dim_products p 
    ON f.product_key = p.product_key
    Where order_date IS NOT NULL

-- 3. Aggregates Product-level metrics:
), Aggregates_CTE AS (
    Select product_key, Product_name, Category, Subcategory, Cost, MAX(order_date) AS last_order_date, DATEDIFF(Month, MIN(order_date), MAX(order_date)) AS Lifespan,
    COUNT(Distinct order_number) AS Total_Orders, SUM(sales_amount) AS Total_Sales, SUM(quantity) AS Total_Quantity, 
    COUNT(Distinct Customer_Key) AS Total_Customers
    From essential_CTE
    Group By product_key, Product_name, category, Subcategory, Cost

--2. Segments Products by revenue to identify High-Performers, Mid-Range or Low-Performers.
), Segments_CTE AS (

    Select product_key, Product_name, Category, Subcategory, Cost, Lifespan, Last_order_date, Total_Orders, 
    Total_Sales, (Total_Sales - Cost) AS Profit,
    Case When (Total_Sales - Cost) >= 1000000 Then 'High-Profit'
        When (Total_Sales - Cost) Between 225155 AND 1000000 Then 'Mid-Profit'
        Else 'Low-Profit'
    END AS Profit_Change,
    Case When Total_Sales > 50000 Then 'High-Performers'
         When Total_Sales <=10000 Then 'Mid-Range'
         Else 'Low-Performers'
    END AS Segment_Products,
    Total_Quantity, Total_Customers, DATEDIFF(Month, last_order_date, GETDATE()) AS Recency,
    Case When Total_Sales = 0 Then 0 
         Else Total_Sales/Total_Orders 
    END AS Avg_Order_Revenue,
    Case When Lifespan = 0 Then Total_Sales
         Else Total_Sales/Lifespan
    END AS Avg_Monthly_Revenue
    From Aggregates_CTE
)
Select *
FROM Segments_CTE;

