-- Reports and analysis--

-- ----------------------------------------------------------------------------------------------------
-- Q1. Coffee consumers count
-- how many people in each city are estimated to consume coffe, given that 25% of the population does?
-- -----------------------------------------------------------------------------------------------------

SELECT 
    city_name, population * 0.25 AS coffee_consumers, city_rank
FROM
    city
ORDER BY coffee_consumers DESC;

-- ---------------------------------------------------------------------------------------------------------------------
-- Q2. Total revenue from coffe sales--
-- what is the total revenue  genreted  from coffee sales  accross  all cities in the last quarter of 2023?
-- ---------------------------------------------------------------------------------------------------------------------

SELECT 
    ci.city_name, SUM(s.total) AS total_revenue
FROM
    sale AS s
        JOIN
    customer AS c ON s.customer_id = c.customer_id
        JOIN
    city AS ci ON ci.city_id = c.city_id
WHERE
    EXTRACT(YEAR FROM s.sale_date) = 2023
        AND EXTRACT(QUARTER FROM s.sale_date) = 4
GROUP BY ci.city_name
ORDER BY total_revenue DESC;

-- -----------------------------------------------------------
-- Q3. Sales count for each product--
-- How  many units of each coffee products have been sold?--
-- -----------------------------------------------------------

SELECT 
    p.product_id,
    p.product_name,
    COUNT(s.product_id) AS unit_sold
FROM
    product AS p
        JOIN
    sale AS s ON p.product_id = s.product_id
GROUP BY p.product_id , p.product_name
ORDER BY unit_sold DESC;

-- -----------------------------------------------------------------
-- Q4.  Average sales amount per city--
-- what is the average sales amount per customer in each city?--
-- steps--
-- city total sale--
-- no. of cus in each city--
-- -----------------------------------------------------------------

select ci.city_name,
count(distinct s.customer_id) as uniqe_custoners,
sum(s.total)as total_sales,
round(sum(s.total)/count(distinct s.customer_id),2) as avg_sale_per_cus,
rank() over( order by sum(s.total)/count(distinct s.customer_id) desc ) as city_rank
from sale as s
join customer as c
on s.customer_id = c.customer_id
join city as ci
on c.city_id = ci.city_id
group by ci.city_name
order by avg_sale_per_cus desc;

-- ----------------------------------------------------------------------------------------
-- Q5. City population and coffe consumers(25%)--
-- provide a list of cities along with their populations and estimated coffee consumers--
-- return city_name,total current customers,estimated coffee consumers(25%)
-- ----------------------------------------------------------------------------------------- 

with city_table as
(SELECT 
     city_name,
     population * .25 as coffee_consumers  
     from city),

customer_table as 
(select 
ci.city_name,
count(distinct c.customer_id) as unique_customer 
from sale as s
join customer as c
on s.customer_id = c.customer_id
join city as ci
on c.city_id = ci.city_id
group by 1)
 
select customer_table.city_name,
city_table.coffee_consumers,
customer_table.unique_customer
from city_table
join customer_table 
on city_table.city_name=customer_table.city_name;

-- OR --

SELECT 
    ci.city_name,
    COUNT(DISTINCT c.customer_id) AS unique_customer,
    ci.population * 0.25 AS coffee_consumers
FROM sale s
JOIN customer c ON s.customer_id = c.customer_id
JOIN city ci ON c.city_id = ci.city_id
GROUP BY ci.city_name, ci.population;

-- ---------------------------------------------------------------------------------
-- Q6. Top selling products by city
-- what are the top 3 selling products in each city based on sales volume?(quantity)
-- -----------------------------------------------------------------------------------

select * from
(select	
ct.city_name, p.product_name,
count(s.sale_id) as total_orders,
dense_rank() over (partition by city_name order by count(s.sale_id) desc) as product_rank  
 from
sale as s
join product as p 
on s.product_id=p.product_id
join customer as c
on s.customer_id=c.customer_id
join city as ct
on c.city_id=ct.city_id
group by ct.city_name, p.product_name) as t1
where product_rank <=3;
-- OR
SELECT *
FROM (
    SELECT *,
           DENSE_RANK() OVER (
               PARTITION BY city_name 
               ORDER BY total_orders DESC
           ) AS product_rank
    FROM (
        SELECT	
            ct.city_name, 
            p.product_name,
            COUNT(s.sale_id) AS total_orders
        FROM sale s
        JOIN product p ON s.product_id = p.product_id
        JOIN customer c ON s.customer_id = c.customer_id
        JOIN city ct ON c.city_id = ct.city_id
        GROUP BY ct.city_name, p.product_name
    ) t
) ranked_data
WHERE product_rank <= 3;

-- ------------------------------------------------------------------------------------------
-- Customer segmentation by city--
-- Q7. How many unique customers are there in each city who have purchased coffe products? --
-- -------------------------------------------------------------------------------------------

select ct.city_name, 
      count(distinct s.customer_id) as unique_customer
  FROM sale as s
        JOIN product p ON s.product_id = p.product_id
        JOIN customer c ON s.customer_id = c.customer_id
        JOIN city ct ON c.city_id = ct.city_id
        where s.product_id between 1 and 14
        group by ct.city_name
        order by unique_customer desc;

-- ------------------------------------------------------------------------------        
-- Q8. Average sale vs rent
-- find each city and their  average sale per customer and avg rent per customer-
-- ------------------------------------------------------------------------------

SELECT 
    ct.city_name,
    ROUND(SUM(s.total) / COUNT(DISTINCT s.customer_id),
            2) AS avg_sale_per_cusstomer,
    ROUND(MAX(estimated_rent) / COUNT(DISTINCT s.customer_id),
            2) AS avg_rent_per_customer
FROM
    sale AS s
        JOIN
    product p ON s.product_id = p.product_id
        JOIN
    customer c ON s.customer_id = c.customer_id
        JOIN
    city ct ON c.city_id = ct.city_id
GROUP BY ct.city_name;

-- --------------------------------------------------------------------------------------------------------------------------
-- monthly sales growth
-- Q9. Sales growth rate calculate the percentage growth(or decline) in sales over different periods (monthly) by each city
-- --------------------------------------------------------------------------------------------------------------------------

with Monthly_sales as
(
select ct.city_name,
     extract(Month from s.sale_date) as Month,
     extract(Year from s.sale_date) as Year,
     sum(s.total) as total_sale
     from 
    sale AS s
        JOIN
    product p ON s.product_id = p.product_id
        JOIN
    customer c ON s.customer_id = c.customer_id
        JOIN
    city ct ON c.city_id = ct.city_id
    group by ct.city_name, Month, Year
),
growth as
(
 select city_name,
 Month, 
 Year, 
 total_sale as Curr_mon_sale,
 LAG (total_sale, 1) over (partition by city_name order by Year, Month) as last_month_sale
 from Monthly_sales
 )
 select city_name, Month, Year,Curr_mon_sale,last_month_sale,

 round((Curr_mon_sale - last_month_sale) /last_month_sale* 100,2 )as Growth_ratio
 from growth
 where last_month_sale is not null ;
 
 -- ----------------------------------------------------------------------------------------------------------------------------------
 -- Q10. Market Potential analysis
 -- Identify top 3 city based on highest sale , return city name, total sale, total rent, total customers, estimated coffee consumer
 -- ----------------------------------------------------------------------------------------------------------------------------------
 
 SELECT 
    ct.city_name,
    SUM(s.total) AS total_sales,ROUND(SUM(s.total) / COUNT(DISTINCT s.customer_id),
            2) AS avg_sale_per_cusstomer,
    MAX(ct.estimated_rent) AS total_rent,
    ROUND(MAX(estimated_rent) / COUNT(DISTINCT s.customer_id),
            2) AS avg_rent_per_customer,
    COUNT(DISTINCT s.customer_id) AS total_customers,
    ROUND(COUNT(DISTINCT s.customer_id) * 0.25, 0) AS estimated_coffee_consumers
FROM sale s
JOIN customer c ON s.customer_id = c.customer_id
JOIN city ct ON c.city_id = ct.city_id
GROUP BY ct.city_name
ORDER BY total_sales DESC;
 
 
 
 
 
 
 
 
 