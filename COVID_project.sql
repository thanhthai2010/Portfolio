/*
Covid 19 Data Exploration 

Skills used: Joins, CTE's,  Windows Functions, Aggregate Functions, Creating Views, Converting Data Types

*/

Select *
From ProjectPortfolio..CovidDeaths
order by 3, 4

--Select *
--From ProjectPortfolio..CovidVaccinations
--order by 3, 4

--Selecting variables
Select location, date, total_cases, new_cases, total_deaths, population
From ProjectPortfolio..CovidDeaths
Where continent is not null
Order by 1,2

--total cases vs total deaths
--Shows likelihood of dying if you contract covid in USA
Select location, date, total_cases, total_deaths, (total_deaths/total_cases)*100 as death_rate
From ProjectPortfolio..CovidDeaths
Where location like '%states%'
and continent is not null
Order by 1,2

--total cases vs population
--Shows what percentage of population got Covid
Select location, date, total_cases, population, (total_cases/population)*100 as infection_rate
From ProjectPortfolio..CovidDeaths
Order by 1,2

--Countries with highest infection rate
Select location, population, MAX(total_cases) as highest_infection_count, MAX((total_cases/population))*100 as infection_rate
From ProjectPortfolio..CovidDeaths
Where continent is not null
Group by location, population
Order by infection_rate DESC

--Countries with highest death counts
Select location, MAX(cast(total_deaths as int)) as total_death_count
From ProjectPortfolio..CovidDeaths
Where continent is not null
Group by location
Order by total_death_count DESC 

--Countries with highest death rate
Select location, population, MAX(CAST (total_deaths as int)) as highest_death_count, MAX((total_deaths/population))*100 as death_rate
From ProjectPortfolio..CovidDeaths
Where continent is not null
Group by location, population
Order by death_rate DESC

--Breakig down by continent
--Shows stotal_death_count by continent
Select continent, MAX(CAST(total_deaths as int)) as total_death_count
From ProjectPortfolio..CovidDeaths
Where continent is not null
Group by continent
Order by total_death_count DESC 

-- Global numbers
/* 
As of 4/30/2021
total_cases = 150,634,722
total_deaths = 3,182,831
death_rate = 2.11%
*/
Select SUM(new_cases) as total_cases, SUM(cast(new_deaths as int)) as total_deaths, SUM(cast(new_deaths as int))/SUM(New_Cases)*100 as death_rate
From ProjectPortfolio..CovidDeaths
where continent is not null 
order by 1,2


--total population vs vaccinations (join death table with vaccination table)
--Shows percentage of population that has received at least one vaccine

Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations, 
SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.Location Order by dea.location, dea.Date) as RollingPeopleVaccinated
--, (RollingPeopleVaccinated/population)*100
From ProjectPortfolio..CovidDeaths dea
Join ProjectPortfolio..CovidVaccinations vac
	On dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null 
order by 2,3


--Using CTE to perform calculation on Partition By in previous query
With PopvsVac (Continent, Location, Date, Population, New_Vaccinations, RollingPeopleVaccinated)
as 
(Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations, 
SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.Location Order by dea.location, dea.Date) as RollingPeopleVaccinated
--, (RollingPeopleVaccinated/population)*100
From ProjectPortfolio..CovidDeaths dea
Join ProjectPortfolio..CovidVaccinations vac
	On dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null 
)
Select *, (RollingPeopleVaccinated/Population)*100
From PopvsVac


-- Vaccination rate by continent
-- Shows what percentage of each continent's population has been vaccinated
Select continent, MAX(population) as population,
MAX(RollingPeopleVaccinated) as total_vaccinated,
(MAX(RollingPeopleVaccinated) * 1.0 / MAX(population)) * 100 as vaccination_rate
From
(
	Select dea.continent, dea.location, dea.population,
	SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.Location Order by dea.location, dea.Date) as RollingPeopleVaccinated
	From ProjectPortfolio..CovidDeaths dea
	Join ProjectPortfolio..CovidVaccinations vac
		On dea.location = vac.location
		and dea.date = vac.date
	Where dea.continent is not null
) vac_data
Group by continent
Order by vaccination_rate DESC


-- Top 10 deadliest days globally
-- Shows the dates with the highest total deaths reported worldwide
Select TOP 10 date, SUM(CAST(new_deaths as int)) as total_daily_deaths
From ProjectPortfolio..CovidDeaths
Where continent is not null
Group by date
Order by total_daily_deaths DESC


-- Global Case Fatality Rate (CFR) over time
-- Measures how lethal the virus was at different points in time
Select date,
	SUM(cast(new_cases as int)) as daily_cases,
	SUM(cast(new_deaths as int)) as daily_deaths,
	(SUM(cast(new_deaths as int)) * 1.0 / NULLIF(SUM(cast(new_cases as int)), 0)) * 100 as daily_death_rate
From ProjectPortfolio..CovidDeaths
Where continent is not null
Group by date
Order by date

-- Creating View to store data for later visualizations
Create View PercentPopulationVaccinated as
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations
, SUM(CONVERT(int,vac.new_vaccinations)) OVER (Partition by dea.Location Order by dea.location, dea.Date) as RollingPeopleVaccinated
From ProjectPortfolio..CovidDeaths dea
Join ProjectPortfolio..CovidVaccinations vac
	On dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null 


-- Creating view for global daily trends
-- Visualizes overall pandemic trends
Create View GlobalCovidTrends as
Select date,
	SUM(cast(new_cases as int)) as total_new_cases,
	SUM(cast(new_deaths as int)) as total_new_deaths,
	(SUM(cast(new_deaths as int)) * 1.0 / NULLIF(SUM(cast(new_cases as int)), 0)) * 100 as death_rate
From ProjectPortfolio..CovidDeaths
Where continent is not null
Group by date