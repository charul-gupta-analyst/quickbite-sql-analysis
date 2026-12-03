create database qucikbite_db;
use qucikbite_db;

-- ==============================================================================
-- PROJECT-2: QUICKBITE | FOOD DELIVERY OPERATIONS DATABASE
-- ==============================================================================

CREATE DATABASE IF NOT EXISTS quickbite_db;
USE quickbite_db;

-- -----------------------------------------------------------------------------
-- SECTION 1: BUSINESS QUESTIONS (Q1 - Q15)
-- -----------------------------------------------------------------------------

-- Q1: Which cities recorded at least one order in 2022, and what were their 
--     total order counts and total revenue?
SELECT 
    r.City,
    COUNT(o.OrderID) AS Total_Orders,
    ROUND(SUM(o.Order_Amount), 2) AS Total_Revenue
FROM FACT_ORDERS o
JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
WHERE YEAR(o.Order_Date) = 2022
GROUP BY r.City
HAVING COUNT(o.OrderID) >= 1
ORDER BY Total_Revenue DESC;


-- Q2: Which cuisine type generates the highest total revenue and order volume 
--     across the platform?
SELECT 
    r.Cuisine_Type,
    COUNT(o.OrderID) AS Total_Orders,
    ROUND(SUM(o.Order_Amount), 2) AS Total_Revenue
FROM FACT_ORDERS o
JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
GROUP BY r.Cuisine_Type
ORDER BY Total_Revenue DESC
LIMIT 1;


-- Q3: What is each restaurant's total orders, total revenue, and average 
--     order value, ranked by total revenue?
SELECT 
    r.Restaurant_Name,
    COUNT(o.OrderID) AS Total_Orders,
    ROUND(SUM(o.Order_Amount), 2) AS Total_Revenue,
    ROUND(AVG(o.Order_Amount), 2) AS Avg_Order_Value,
    DENSE_RANK() OVER (ORDER BY SUM(o.Order_Amount) DESC) AS Revenue_Rank
FROM FACT_ORDERS o
JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
GROUP BY r.RestaurantID, r.Restaurant_Name
ORDER BY Revenue_Rank;


-- Q4: What is the highest single order amount ever recorded per restaurant, 
--     along with the restaurant name and cuisine type?
SELECT 
    r.Restaurant_Name,
    r.Cuisine_Type,
    MAX(o.Order_Amount) AS Highest_Single_Order_Amount
FROM FACT_ORDERS o
JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
GROUP BY r.RestaurantID, r.Restaurant_Name, r.Cuisine_Type
ORDER BY Highest_Single_Order_Amount DESC;


-- Q5: Who are the top 10 customers by lifetime spend, and what are their 
--     cities, total orders, and total amount spent?
SELECT 
    c.Customer_Name,
    c.City,
    COUNT(o.OrderID) AS Total_Orders,
    ROUND(SUM(o.Order_Amount), 2) AS Total_Spent
FROM FACT_ORDERS o
JOIN DIM_CUSTOMER c ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.Customer_Name, c.City
ORDER BY Total_Spent DESC
LIMIT 10;


-- Q6: What is each delivery agent's total deliveries completed and average 
--     delivery time, ranked by total deliveries?
SELECT 
    a.Agent_Name,
    COUNT(o.OrderID) AS Total_Deliveries,
    ROUND(AVG(o.Delivery_Minutes), 2) AS Avg_Delivery_Time_Minutes,
    DENSE_RANK() OVER (ORDER BY COUNT(o.OrderID) DESC) AS Deliveries_Rank
FROM FACT_ORDERS o
JOIN DIM_DELIVERY_AGENT a ON o.AgentID = a.AgentID
GROUP BY a.AgentID, a.Agent_Name
ORDER BY Deliveries_Rank;


-- Q7: What is the average delivery time per city, ordered from fastest to slowest?
SELECT 
    r.City,
    ROUND(AVG(o.Delivery_Minutes), 2) AS Avg_Delivery_Time_Minutes
FROM FACT_ORDERS o
JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
GROUP BY r.City
ORDER BY Avg_Delivery_Time_Minutes ASC;


-- Q8: Which restaurants received orders in 2023 but had zero orders in 2022?
SELECT DISTINCT 
    r.Restaurant_Name
FROM FACT_ORDERS o
JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
WHERE YEAR(o.Order_Date) = 2023
  AND r.RestaurantID NOT IN (
      SELECT DISTINCT RestaurantID 
      FROM FACT_ORDERS 
      WHERE YEAR(Order_Date) = 2022
  );


-- Q9: Which customers placed more than 5 orders and maintained an average 
--     order value above ₹600?
SELECT 
    c.Customer_Name,
    COUNT(o.OrderID) AS Total_Orders,
    ROUND(AVG(o.Order_Amount), 2) AS Avg_Order_Value
FROM FACT_ORDERS o
JOIN DIM_CUSTOMER c ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.Customer_Name
HAVING COUNT(o.OrderID) > 5 AND AVG(o.Order_Amount) > 600
ORDER BY Total_Orders DESC, Avg_Order_Value DESC;


-- Q10: What are the total revenue, total orders, and average order value 
--      for each year from 2020 to 2023?
SELECT 
    YEAR(Order_Date) AS Order_Year,
    ROUND(SUM(Order_Amount), 2) AS Total_Revenue,
    COUNT(OrderID) AS Total_Orders,
    ROUND(AVG(Order_Amount), 2) AS Avg_Order_Value
FROM FACT_ORDERS
WHERE YEAR(Order_Date) BETWEEN 2020 AND 2023
GROUP BY YEAR(Order_Date)
ORDER BY Order_Year;


-- Q11: For each cuisine type, which restaurant holds the highest average 
--      order rating, and what are its total orders?
WITH CuisineRatings AS (
    SELECT 
        r.Cuisine_Type,
        r.Restaurant_Name,
        ROUND(AVG(o.Rating), 2) AS Avg_Rating,
        COUNT(o.OrderID) AS Total_Orders,
        DENSE_RANK() OVER (
            PARTITION BY r.Cuisine_Type 
            ORDER BY AVG(o.Rating) DESC
        ) AS Rating_Rank
    FROM FACT_ORDERS o
    JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
    WHERE o.Rating IS NOT NULL
    GROUP BY r.Cuisine_Type, r.RestaurantID, r.Restaurant_Name
)
SELECT 
    Cuisine_Type,
    Restaurant_Name,
    Avg_Rating,
    Total_Orders
FROM CuisineRatings
WHERE Rating_Rank = 1;


-- Q12: What is the transaction count, total revenue, and percentage revenue 
--      share for each payment mode?
SELECT 
    Payment_Mode,
    COUNT(OrderID) AS Transaction_Count,
    ROUND(SUM(Order_Amount), 2) AS Total_Revenue,
    ROUND(
        SUM(Order_Amount) / (SELECT SUM(Order_Amount) FROM FACT_ORDERS) * 100, 
        2
    ) AS Revenue_Share_Percentage
FROM FACT_ORDERS
GROUP BY Payment_Mode
ORDER BY Total_Revenue DESC;


-- Q13: Which restaurant achieved the highest percentage revenue growth from 2022 to 2023?
WITH YearlyRestaurantRevenue AS (
    SELECT 
        r.RestaurantID,
        r.Restaurant_Name,
        SUM(CASE WHEN YEAR(o.Order_Date) = 2022 THEN o.Order_Amount ELSE 0 END) AS Revenue_2022,
        SUM(CASE WHEN YEAR(o.Order_Date) = 2023 THEN o.Order_Amount ELSE 0 END) AS Revenue_2023
    FROM FACT_ORDERS o
    JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
    WHERE YEAR(o.Order_Date) IN (2022, 2023)
    GROUP BY r.RestaurantID, r.Restaurant_Name
)
SELECT 
    Restaurant_Name,
    ROUND(Revenue_2022, 2) AS Revenue_2022,
    ROUND(Revenue_2023, 2) AS Revenue_2023,
    ROUND(((Revenue_2023 - Revenue_2022) / Revenue_2022) * 100, 2) AS YoY_Growth_Percentage
FROM YearlyRestaurantRevenue
WHERE Revenue_2022 > 0
ORDER BY YoY_Growth_Percentage DESC
LIMIT 1;


-- Q14: For the 5 most active customers by total orders, what are their orders 
--      and revenue broken down by year (2020–2023)?
WITH Top5Customers AS (
    SELECT 
        CustomerID
    FROM FACT_ORDERS
    GROUP BY CustomerID
    ORDER BY COUNT(OrderID) DESC
    LIMIT 5
)
SELECT 
    c.CustomerID,
    c.Customer_Name,
    YEAR(o.Order_Date) AS Order_Year,
    COUNT(o.OrderID) AS Yearly_Orders,
    ROUND(SUM(o.Order_Amount), 2) AS Yearly_Revenue
FROM FACT_ORDERS o
JOIN DIM_CUSTOMER c ON o.CustomerID = c.CustomerID
WHERE o.CustomerID IN (SELECT CustomerID FROM Top5Customers)
  AND YEAR(o.Order_Date) BETWEEN 2020 AND 2023
GROUP BY c.CustomerID, c.Customer_Name, YEAR(o.Order_Date)
ORDER BY c.CustomerID, Order_Year;


-- Q15: For each city, how many delivery agents are assigned, and what is the 
--      total orders delivered and average orders per agent?
SELECT 
    a.City,
    COUNT(DISTINCT a.AgentID) AS Total_Agents,
    COUNT(o.OrderID) AS Total_Orders_Delivered,
    ROUND(COUNT(o.OrderID) / COUNT(DISTINCT a.AgentID), 2) AS Avg_Orders_Per_Agent
FROM DIM_DELIVERY_AGENT a
LEFT JOIN FACT_ORDERS o ON a.AgentID = o.AgentID
GROUP BY a.City
ORDER BY Total_Orders_Delivered DESC;



-- -----------------------------------------------------------------------------
-- SECTION 2: DATA ANOMALY DETECTION QUERIES (Q16 - Q21)
-- -----------------------------------------------------------------------------

-- Q16: Are there customers who share the same name and email address but have 
--      been assigned different CustomerIDs?
SELECT 
    Customer_Name,
    Email,
    GROUP_CONCAT(CustomerID) AS Duplicate_CustomerIDs,
    COUNT(*) AS ID_Count
FROM DIM_CUSTOMER
GROUP BY Customer_Name, Email
HAVING COUNT(*) > 1;


-- Q17: Did any delivery agent complete an unusually high number of orders 
--      (more than 50) on a single calendar day? Show date and order count.
SELECT 
    AgentID,
    Order_Date,
    COUNT(OrderID) AS Daily_Order_Count
FROM FACT_ORDERS
GROUP BY AgentID, Order_Date
HAVING COUNT(OrderID) > 50
ORDER BY Daily_Order_Count DESC;


-- Q18: Which orders have an Order_Amount more than 3 times the platform-wide 
--      average order amount?
SELECT 
    OrderID,
    CustomerID,
    RestaurantID,
    Order_Date,
    Order_Amount
FROM FACT_ORDERS
WHERE Order_Amount > 3 * (SELECT AVG(Order_Amount) FROM FACT_ORDERS)
ORDER BY Order_Amount DESC;


-- Q19: Which orders had a Delivery_Minutes value exceeding 180 minutes? 
--      Include restaurant name, agent name, city, and delivery time.
SELECT 
    o.OrderID,
    r.Restaurant_Name,
    a.Agent_Name,
    r.City,
    o.Delivery_Minutes
FROM FACT_ORDERS o
JOIN DIM_RESTAURANT r ON o.RestaurantID = r.RestaurantID
JOIN DIM_DELIVERY_AGENT a ON o.AgentID = a.AgentID
WHERE o.Delivery_Minutes > 180
ORDER BY o.Delivery_Minutes DESC;


-- Q20: Are there any orders in Fact_Orders where the Order_Date is earlier 
--      than the customer's Member_Since date?
SELECT 
    o.OrderID,
    o.CustomerID,
    c.Customer_Name,
    o.Order_Date,
    c.Member_Since
FROM FACT_ORDERS o
JOIN DIM_CUSTOMER c ON o.CustomerID = c.CustomerID
WHERE o.Order_Date < c.Member_Since
ORDER BY o.Order_Date;


-- Q21: List all orders placed by CustomerIDs identified as duplicates (same name 
--      and email as another customer), showing order details and both original 
--      and duplicate CustomerIDs.
WITH DuplicateCustomers AS (
    SELECT 
        c1.CustomerID AS Duplicate_CustomerID,
        c2.CustomerID AS Original_CustomerID,
        c1.Customer_Name,
        c1.Email
    FROM DIM_CUSTOMER c1
    JOIN DIM_CUSTOMER c2 ON c1.Customer_Name = c2.Customer_Name 
                        AND c1.Email = c2.Email 
                        AND c1.CustomerID > c2.CustomerID
)
SELECT 
    o.OrderID,
    d.Duplicate_CustomerID,
    d.Original_CustomerID,
    d.Customer_Name,
    d.Email,
    o.RestaurantID,
    o.Order_Date,
    o.Order_Amount
FROM FACT_ORDERS o
JOIN DuplicateCustomers d ON o.CustomerID = d.Duplicate_CustomerID
ORDER BY d.Duplicate_CustomerID, o.Order_Date;