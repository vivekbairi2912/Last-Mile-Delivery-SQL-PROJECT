CREATE DATABASE lastmile_delivery;

use lastmile_delivery;


CREATE TABLE customers (
    customer_id varchar(20) PRIMARY KEY,
    customer_name VARCHAR(50),
    city VARCHAR(50),
    delivery_zone_id varchar(30),
    preferred_time_slot VARCHAR(50),
    customer_type VARCHAR(30),
    account_since DATE
);

CREATE TABLE orders (
    order_id VARCHAR(20) PRIMARY KEY,
    customer_id VARCHAR(20),
    order_date DATE,
    delivery_zone_id VARCHAR(30),
    package_weight_kg DECIMAL(10,2),
    service_type VARCHAR(30),
    priority VARCHAR(20),
    total_value DECIMAL(10,2),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE drivers (
    driver_id VARCHAR(20) PRIMARY KEY,
    driver_name VARCHAR(100),
    hire_date DATE,
    rating DECIMAL(3,2),
    employment_type VARCHAR(30),
    is_active BOOLEAN
);

CREATE TABLE vehicles (
    vehicle_id VARCHAR(30) PRIMARY KEY,
    vehicle_type VARCHAR(50),
    fuel_type VARCHAR(30),
    max_payload_kg DECIMAL(10,2),
    depot VARCHAR(50),
    last_service_date DATE,
    is_active BOOLEAN
);
CREATE TABLE deliveries_staging (
    delivery_id VARCHAR(30),
    order_id VARCHAR(20),
    driver_id VARCHAR(20),
    vehicle_id VARCHAR(30),
    assigned_date VARCHAR(30),
    actual_delivery_date VARCHAR(30),
    status VARCHAR(30),
    delivery_attempt VARCHAR(10),
    distance_km VARCHAR(20),
    delivery_duration_min VARCHAR(20));

SHOW TABLES;
select * from customers;

ALTER TABLE drivers
MODIFY COLUMN is_active VARCHAR(5);

ALTER TABLE vehicles
MODIFY COLUMN is_active VARCHAR(5);


SELECT COUNT(*) FROM deliveries;
SELECT status, COUNT(*)
FROM deliveries
GROUP BY status;

SELECT COUNT(*) FROM deliveries_staging;
rename table deliveries_staging to deliveries;

SELECT status, COUNT(*)
FROM deliveries
where status='Failed';
SELECT delivery_id, COUNT(*)
FROM deliveries
GROUP BY delivery_id
HAVING COUNT(*) > 1;
SELECT
    SUM(delivery_id IS NULL) AS missing_delivery_id,
    SUM(order_id IS NULL) AS missing_order_id,
    SUM(driver_id IS NULL) AS missing_driver_id,
    SUM(vehicle_id IS NULL) AS missing_vehicle_id,
    SUM(assigned_date IS NULL) AS missing_assigned_date,
    SUM(actual_delivery_date IS NULL) AS missing_actual_date,
    SUM(status IS NULL) AS missing_status
FROM deliveries;

SELECT order_id, COUNT(*) AS delivery_count
FROM deliveries
GROUP BY order_id
HAVING COUNT(*) > 1;

show tables;
SHOW CREATE TABLE deliveries;
SHOW CREATE TABLE orders;
SHOW CREATE TABLE drivers;
SHOW CREATE TABLE vehicles;
SHOW CREATE TABLE customers;


UPDATE deliveries
SET actual_delivery_date = NULL
WHERE actual_delivery_date = '';
SELECT COUNT(*)
FROM deliveries
WHERE actual_delivery_date = '';

ALTER TABLE deliveries
MODIFY delivery_id VARCHAR(30) NOT NULL,
MODIFY order_id VARCHAR(20),
MODIFY driver_id VARCHAR(20),
MODIFY vehicle_id VARCHAR(30),
MODIFY assigned_date DATE,
MODIFY actual_delivery_date DATE,
MODIFY delivery_attempt INT,
MODIFY distance_km DECIMAL(10,2),
MODIFY delivery_duration_min INT;

ALTER TABLE deliveries
ADD PRIMARY KEY (delivery_id);
ALTER TABLE deliveries
ADD CONSTRAINT fk_delivery_order
FOREIGN KEY (order_id) REFERENCES orders(order_id);
ALTER TABLE deliveries
ADD CONSTRAINT fk_delivery_driver
FOREIGN KEY (driver_id) REFERENCES drivers(driver_id);
ALTER TABLE deliveries
ADD CONSTRAINT fk_delivery_vehicle
FOREIGN KEY (vehicle_id) REFERENCES vehicles(vehicle_id);


SHOW CREATE TABLE deliveries;

##Basic Analysis / Data Exploration

#What is the total number of customers?
SELECT count(*) AS Toal_Customers FROM customers;

#What is the total number of orders?
SELECT count(*) AS Total_Orders FROM orders;

#What is the total number of deliveries?
SELECT count(*) AS Total_Deliveries FROM deliveries;

#What are the different service types available?
SELECT DISTINCT service_type from orders;

#How many drivers are currently active?
SELECT COUNT(*) AS ACTIVE_DRIVERS from drivers
WHERE is_active ='yes';

#What are the different vehicle types?
SELECT DISTINCT vehicle_type from vehicles;

#What is the total order value?
SELECT SUM(total_value) from orders;

#What is the average package weight?
SELECT AVG(package_weight_kg) AS AVERAGE_PACKAGE_WEIGHT FROM orders;


##Understand Delivery Demand
#Compare the number of orders across delivery zones.
SELECT delivery_zone_id, count(*) as no_of_Zones from orders
GROUP BY delivery_zone_id
ORDER BY no_of_Zones DESC;

#Compare orders across different service types.
SELECT service_type, count(*) as no_of_services from orders
GROUP BY service_type
ORDER BY no_of_services DESC;

#Compare orders based on priority.
SELECT priority, count(*) as no_of_orders from orders
GROUP BY priority
ORDER BY  no_of_orders DESC;

#Examine how order volume changes over time.
SELECT DATE_FORMAT(order_date, '%Y-%m') as order_month,
COUNT(*) AS total_orders from orders
GROUP BY order_month
ORDER BY total_orders  DESC;

#Look at order value across different groups.
 SELECT service_type,SUM(total_value) as total_value,avg(total_value) as avg_value from orders
 GROUP BY service_type
 ORDER BY total_value DESC;
 
## Understand Customer Order Behaviour
#Compare customers based on the number of orders they place.
SELECT c.customer_id ,c.customer_name ,count(o.order_id) AS no_of_orders
FROM customers c
inner join orders o on c.customer_id = o.customer_id
GROUP BY customer_id,customer_name
ORDER BY no_of_orders DESC;



#Identify customers with higher total order value.
SELECT c.customer_id ,c.customer_name ,sum(o.total_value) AS total_orders_value
FROM orders o
inner join customers c on c.customer_id = o.customer_id
GROUP BY customer_id,customer_name
ORDER BY total_orders_value DESC;


#Compare customer activity across delivery zones.
SELECT c.delivery_zone_id,
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(o.order_id) AS total_orders FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.delivery_zone_id
ORDER BY total_orders DESC;

#Look at differences between business and individual customers.
SELECT c.customer_type,count(o.order_id) as difference from customers c
inner join orders o on o.customer_id=c.customer_id
GROUP BY customer_type
ORDER BY difference DESC;

#Examine customer ordering patterns over time.
SELECT DATE_FORMAT(order_date, '%Y-%m') as order_month,
COUNT(order_id) AS total_orders from orders
GROUP BY order_month
ORDER BY total_orders  DESC;

##4.3 Evaluate Delivery Performance
#Compare delivery outcomes across different zones (zone information is on the orders table, so you will need to connect orders and deliveries).

SELECT o.delivery_zone_id ,d.status, count(*) as no_of_deliveries FROM orders o
inner join deliveries d on d.order_id=o.order_id
GROUP BY delivery_zone_id,status
ORDER BY no_of_deliveries desc;

SELECT
    o.delivery_zone_id,
    SUM(CASE WHEN d.status = 'Delivered' THEN 1 ELSE 0 END) AS Delivered,
    SUM(CASE WHEN d.status = 'Failed' THEN 1 ELSE 0 END) AS Failed,
    SUM(CASE WHEN d.status = 'Rescheduled' THEN 1 ELSE 0 END) AS Rescheduled,
    SUM(CASE WHEN d.status = 'Pending' THEN 1 ELSE 0 END) AS Pending
FROM orders o
INNER JOIN deliveries d
    ON o.order_id = d.order_id
GROUP BY o.delivery_zone_id
ORDER BY o.delivery_zone_id;

#Examine delivery duration.
SELECT AVG(delivery_duration_min) AS avg_delivery_duration FROM deliveries;

#Compare delivery outcomes by status (Delivered, Failed, Pending, Rescheduled) — these are not a simple success/failure split, so consider what each status actually represents.
SELECT status,count(*) as total_deliveries from deliveries
GROUP BY status
ORDER BY total_deliveries DESC;

#Identify areas with higher delivery activity or poorer outcomes.
SELECT o.delivery_zone_id , count(*) as no_of_deliveries FROM orders o
inner join deliveries d on d.order_id=o.order_id
GROUP BY delivery_zone_id
ORDER BY no_of_deliveries desc;

#Compare delivery performance over time.
SELECT status,DATE_FORMAT(assigned_date, '%Y-%m') as order_month,
COUNT(delivery_id) AS total_orders from deliveries
GROUP BY order_month,status
ORDER BY total_orders  DESC;

##Understand Driver and Vehicle Performance
#Compare the number of deliveries handled by drivers.
SELECT o.driver_id,o.driver_name,count(d.delivery_id) as no_of_deliveries from deliveries d
inner join drivers o on o.driver_id =d.driver_id
GROUP BY driver_id, driver_name
ORDER BY no_of_deliveries DESC;

#Compare driver performance across delivery outcomes.
SELECT o.driver_id,o.driver_name,count(rating) as D_performance from deliveries d
inner join drivers o on o.driver_id =d.driver_id
GROUP BY driver_id, driver_name
ORDER BY  D_performance DESC;

SELECT o.driver_id,o.driver_name,d.status,COUNT(d.delivery_id) AS total_deliveries
FROM deliveries d
INNER JOIN drivers o ON o.driver_id = d.driver_id
GROUP BY o.driver_id, o.driver_name, d.status
ORDER BY o.driver_id, total_deliveries DESC;

#Examine delivery duration across drivers.
SELECT o.driver_id,o.driver_name,avg(d.distance_km),avg(delivery_duration_min) as Duration from deliveries d
inner join drivers o on o.driver_id =d.driver_id
GROUP BY o.driver_id
ORDER BY  Duration DESC;

#Compare vehicle usage across different vehicle types.
SELECT v.vehicle_type,COUNT(d.delivery_id) AS total_deliveries FROM vehicles v
INNER JOIN deliveries d ON v.vehicle_id = d.vehicle_id
GROUP BY v.vehicle_type
ORDER BY total_deliveries DESC;


#Look at delivery performance across different vehicles.

SELECT v.vehicle_type,d.status,COUNT(d.delivery_id) AS total_deliveries,AVG(d.distance_km) AS avg_distance,
    AVG(d.delivery_duration_min) AS avg_duration FROM vehicles v
INNER JOIN deliveries d ON v.vehicle_id = d.vehicle_id
GROUP BY v.vehicle_type, d.status
ORDER BY v.vehicle_type, total_deliveries DESC;

#Identify Delivery Problems
#Examine which deliveries required multiple attempts before succeeding.
SELECT order_id,count(delivery_attempt) as multiple_attempts from deliveries
WHERE status='Delivered'
GROUP BY order_id 
HAVING multiple_attempts >2;

#Identify common delivery statuses and problem patterns.
SELECT status,COUNT(delivery_id) AS total_deliveries FROM deliveries
GROUP BY status
ORDER BY total_deliveries DESC;

#Compare delivery performance for orders with multiple attempts.
SELECT
    order_id,
    MAX(delivery_attempt) AS total_attempts,
    COUNT(CASE WHEN status = 'Delivered' THEN 1 END) AS successful,
    COUNT(CASE WHEN status = 'Failed' THEN 1 END) AS failed,
    COUNT(CASE WHEN status = 'Rescheduled' THEN 1 END) AS rescheduled,
    AVG(delivery_duration_min) AS avg_duration
FROM deliveries
GROUP BY order_id
HAVING MAX(delivery_attempt) > 1
ORDER BY total_attempts DESC;

#Examine whether certain zones experience more delivery problems.
SELECT o.delivery_zone_id,d.status,COUNT(d.delivery_id) AS total_deliveries
FROM orders o
INNER JOIN deliveries d ON o.order_id = d.order_id
WHERE d.status IN ('Failed', 'Pending', 'Rescheduled')
GROUP BY o.delivery_zone_id, d.status
ORDER BY total_deliveries DESC;

SELECT * FROM customers;
SELECT * FROM drivers;
SELECT * FROM orders;
SELECT * FROM vehicles;
SELECT * FROM deliveries;

DESCRIBE orders;
DESCRIBE drivers;
DESCRIBE vehicles;