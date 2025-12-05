/*BIXI Project Deliverable Queries
Jonathan Park
johnny.park@uwaterloo.ca
Script contains queries related to the questions to answer in the bixi project assignment.

-- No NULL values found from previous inspection of data when queries made for IS NULL 
*/

USE bixi; -- utilize the bixi data schema 

--
/* Q1 - Overall view of volume usage and influencing factors */
--

-- Q1.1 - Q1.2 - total trips in 2016 (total = 3917401) and 2017 (total = 4666765)
SELECT 
    YEAR(start_date) AS year_, COUNT(*) AS total_trips
FROM
    trips
GROUP BY year_;


-- Q1.3 - Q1.4 - total trips in 2016/2017 grouped by month (numerical value)
SELECT 
    YEAR(start_date) AS year_,
    MONTHNAME(start_date) AS month_,
    COUNT(*) AS total_trips
FROM
    trips
GROUP BY year_ , month_
ORDER BY year_ , MONTH(month_) ASC; 


/* Q1.5 average trips a day for each year-month combination 
- nested subquery_1 outputs a table with columns of the year, month, total days in the month, and the total number of trips for each year-month combination
- the next query_2 takes the output from subquery_1 and calculates average trips per day by taking total_trips (e.g., in May 2017), and dividing it by total_days_in_month (e.g., 31 days in May 2017); the output is rounded up
- the output is then saved in a table called "working_table1"

- idea for using LAST_DAY clause (https://stackoverflow.com/questions/32968328/how-to-get-last-day-of-month-in-mysql-by-giving-month-and-year-as-input) and source doc (https://dev.mysql.com/doc/refman/8.0/en/date-and-time-functions.html#function_last-day)
*/

DROP TABLE IF EXISTS working_table1;
CREATE TABLE working_table1
SELECT 
    year_,
    month_,
    CEILING(total_trips / total_days_in_month) AS avg_trips_per_day -- calculate ratio of total trips in a month / total days in a month to get avg trips per day
FROM
    (
    SELECT 
            YEAR(start_date) AS year_,
            MONTHNAME(start_date) AS month_,
            DAY(LAST_DAY(start_date)) AS total_days_in_month,
            COUNT(*) AS total_trips
    FROM
        trips
    GROUP BY year_ , month_ , total_days_in_month
    ) AS temp_table;
    
--
/* Q2 - Overall view of membership status and number of trips*/
--

-- Q2.1 total trips in 2017 by membership status
-- the query aggregates the total_trips, relabels the is_member feature with Yes or No, and filters the output for only 2017 data
SELECT 
    YEAR(start_date) AS year_,
    COUNT(*) AS total_trips,
    IF(is_member = 1, 'Yes', 'No') AS is_member
FROM
    trips
WHERE
    YEAR(start_date) = '2017'
GROUP BY year_ , is_member;


/* Q2.2 fraction of total trips in 2017 done by members grouped by month 
- subquery_1 outputs the total trips completed by members and non-members for each year-month combination
- the next query_2 takes the proportion of trips for a given month/year (e.g., trips completed by members only in May 2017) and divides it by the total trips by both members and non-members for the corresponding month to retrieve fraction_total_trips
- these fractions can be converted into percentage here but this was completed by exporting the data to a csv; other queries below were converted into percentage

- idea for ORDER BY FIELD clause, retrieved from (https://forums.phpfreaks.com/topic/258929-order-by-month-name/)
*/

SELECT year_, month_, is_member, total_trips, total_trips / (SUM(total_trips) OVER (PARTITION BY year_, month_)) AS fraction_total_trips
FROM 
	(
	SELECT 
		YEAR(start_date) AS year_,
		MONTHNAME(start_date) AS month_,
		COUNT(*) AS total_trips,
		IF(is_member = 1, 'Yes', 'No') AS is_member
	FROM
		trips
	WHERE
		YEAR(start_date) = '2017'
	GROUP BY year_ , month_, is_member
	ORDER BY MONTH(month_)
	) AS temp_table2
ORDER BY FIELD(month_,'April','May','June','July', 'August', 'September', 'October', 'November'), is_member
;



--
/* Q3 - answer questions related to Q2 queries*/
--
-- Q3.1 which time of year is the demand for Bixi bikes at its peak?
-- July is the answer
SELECT YEAR(start_date) AS year_, MONTHNAME(start_date) AS month_, COUNT(*) AS total_trips
FROM trips
WHERE YEAR(start_date) = '2017'
GROUP BY year_, month_
ORDER BY total_trips DESC
LIMIT 1
;

/* Q3.2 if you were to offer non-members special promotion to convert them to member, when would you do it?
- the query counts the total trip for each month in 2017 and filters the data to output only the trips taken by non-members

- the summer season/months would be a great period to convert non-members to members; refer to report writing section ("Insights to User Behaviour")
*/

SELECT YEAR(start_date) AS year_, MONTHNAME(start_date) AS month_, COUNT(*) AS total_trips,
IF(is_member = 1, 'Yes', 'No') AS is_member_status
FROM trips
WHERE YEAR(start_date) = '2017' AND is_member = 'No'
GROUP BY year_, month_, is_member_status
ORDER BY FIELD(month_,'April','May','June','July', 'August', 'September', 'October', 'November');


--
/* Q4 - station popularity*/
--

/* Q4.1 - name of 5 most popular starting stations? 
- solved WITHOUT subqueries

- query aggregates all the start trips by the start_station_code number in the "trips" table
- then with the JOIN/INNERJOIN clause, the "trips" table was joined with the "stations" table by matching the starting_station_code from trips to the code from "stations"
- matching the codes gave us the station names that only existed in the "stations" table
- data was then ordered by descending order and limited to 5 rows
*/
SELECT stations.name AS station_name, stations.code AS station_code, COUNT(trips.start_station_code) AS total_start_trips
FROM trips
JOIN stations
ON trips.start_station_code = stations.code
GROUP BY station_name, station_code
ORDER BY total_start_trips DESC
LIMIT 5; -- query run time ~ 8.516 sec / 0.000 sec


-- Q4.2 - solve Q4.1 WITH subqueries
-- similar process to Q4.1 but data was first aggregated and filtered for the 5 most popular starting stations by station code in subquery_1 as a table named "top_5_stations"
-- the next query_2 joins the "top_5_stations" table with the "stations" table to extract station name
SELECT stations.name, stations.code AS station_code, total_start_trips
FROM 
(
	SELECT start_station_code,  COUNT(start_station_code) AS total_start_trips
	FROM trips
	GROUP BY start_station_code
	ORDER BY total_start_trips DESC
	LIMIT 5) 
    AS top_5_stations
JOIN stations
ON top_5_stations.start_station_code = stations.code; -- query run time ~ 3.532 sec / 0.000 sec



--
/* Q5 - station popularity*/
--
-- Q5.1 - what is the distribution of starts and ends for station Mackay / de Maisonneuve (Station Code 6100)
-- a new column titled "time_of_day" was formed, which categorized the time stamp from each trip as morning, afternoon, evening or night (refer to "Methodology" in report)
-- trips were then aggregated and filter for by station 6100 and time_of_day

SELECT COUNT(*) AS total_trips,
IF(start_station_code = 6100, 'start', 'end') AS at_station_6100,
	CASE
		   WHEN HOUR(start_date) BETWEEN 7 AND 11 THEN "morning"
		   WHEN HOUR(start_date) BETWEEN 12 AND 16 THEN "afternoon"
		   WHEN HOUR(start_date) BETWEEN 17 AND 21 THEN "evening"
		   ELSE "night"
		   END AS time_of_day
FROM trips
WHERE start_station_code = '6100' OR end_station_code = '6100'
GROUP BY at_station_6100, time_of_day
ORDER BY FIELD(time_of_day,'morning','afternoon','evening','night');

  
--
/* Q6 - List all stations for which at least 10% of start trips are round trips*/
--

-- Q6.1 count number of starting trips per station
SELECT start_station_code, COUNT(*) AS total_start_trips
FROM trips
GROUP BY start_station_code; 

-- Q6.2 count round trips for each station
SELECT start_station_code, COUNT(*) AS total_round_trips
FROM trips
WHERE start_station_code = end_station_code
GROUP BY start_station_code; -- query duration ~134.359 sec / 0.000 sec

-- Q6.3 calculate fraction of round trips to total number of starting trips for each station

SELECT trips.start_station_code AS station_code, COUNT(*) AS start_trips_total, round_trips_total
FROM trips
	JOIN 
			(SELECT start_station_code AS station_code, COUNT(*) AS round_trips_total
			FROM trips
			WHERE start_station_code = end_station_code
			GROUP BY station_code) AS round_trips_table
	ON trips.start_station_code = round_trips_table.station_code
GROUP BY station_code; -- query duration 134.375 sec / 0.000 sec


/* Q6.4 filter station with at least 500 starting trips total and 10% of those trips are round trips
- nested subquery_1 calculates round_trips_total per station from the trips table
- then subquery_2 calculates the start_trips_total in the trips table for each station and combines the column of round_trips_total from subquery_1
- then query_3 takes round_trips_total and divides by start_trips_total to retrieve the fraction value and converted to percentage
- then the data is filtered by taking only the stations that had > 500 start_trips_total and 10% of those being round trips
*/

SELECT station_code, stations.name, ROUND(round_trips_total/start_trips_total * 100, 2) AS percent_of_round_to_start_trips
FROM
		(
		SELECT trips.start_station_code AS station_code, COUNT(*) AS start_trips_total, round_trips_total
		FROM trips
			JOIN 
					(SELECT start_station_code AS station_code, COUNT(*) AS round_trips_total
					FROM trips
					WHERE start_station_code = end_station_code
					GROUP BY station_code) AS round_trips_table
			ON trips.start_station_code = round_trips_table.station_code
		GROUP BY station_code
		) AS temp_table
	JOIN stations
	ON temp_table.station_code = stations.code
WHERE start_trips_total >= 500 AND ROUND(round_trips_total/start_trips_total * 100, 2) >= 10
GROUP BY station_code, stations.name, start_trips_total, round_trips_total
ORDER BY percent_of_round_to_start_trips ASC; -- query duration ~137.734 sec / 0.000 sec




