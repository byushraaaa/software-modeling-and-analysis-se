/*
  eSky.com coursework database - beginner-friendly version
  Focus: one booking has one flight, an optional hotel, and one or more passengers.
  Many-to-many: BOOKING <-> PASSENGER through BOOKING_PASSENGER.
  Second many-to-many: HOTEL <-> AMENITY through HOTEL_AMENITY.
  Sample dataset: 10 customers, 10 passengers, 10 flights, 8 hotels, 10 destinations, 6 amenities, 48 bookings.
*/
IF DB_ID(N'eSkyCoursework') IS NULL
    CREATE DATABASE eSkyCoursework;
GO
USE eSkyCoursework;
GO

-- 1. Currency
IF OBJECT_ID(N'dbo.CURRENCY', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CURRENCY (
        CurrencyId INT IDENTITY(1,1) PRIMARY KEY,
        CurrencyCode CHAR(3) NOT NULL UNIQUE,
        CurrencyName NVARCHAR(40) NOT NULL,
        ExchangeRateToEUR DECIMAL(10,6) NOT NULL CONSTRAINT DF_CURRENCY_ExchangeRate DEFAULT 1.000000
    );
END;
GO

IF COL_LENGTH(N'dbo.CURRENCY', N'ExchangeRateToEUR') IS NULL
    ALTER TABLE dbo.CURRENCY ADD ExchangeRateToEUR DECIMAL(10,6) NOT NULL
        CONSTRAINT DF_CURRENCY_ExchangeRate DEFAULT 1.000000;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_CURRENCY_ExchangeRate')
    ALTER TABLE dbo.CURRENCY ADD CONSTRAINT CK_CURRENCY_ExchangeRate CHECK (ExchangeRateToEUR > 0);
GO

-- Extra illustrative currencies for Power BI comparisons.
-- Rates are fixed demo values for coursework, not live exchange rates.
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'CHF')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('CHF', N'Swiss Franc', 1.050000);
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'TRY')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('TRY', N'Turkish Lira', 0.028000);
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'CZK')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('CZK', N'Czech Koruna', 0.040000);
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'PLN')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('PLN', N'Polish Zloty', 0.230000);
GO
-- Destination lookup keeps city, country, airport and region details together.
IF OBJECT_ID(N'dbo.DESTINATION', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DESTINATION (
        DestinationId INT IDENTITY(1,1) PRIMARY KEY,
        CityName NVARCHAR(80) NOT NULL UNIQUE,
        CountryName NVARCHAR(80) NOT NULL,
        CountryCode CHAR(2) NOT NULL,
        AirportCode CHAR(3) NOT NULL UNIQUE,
        Region NVARCHAR(40) NOT NULL
    );
END;
GO

-- 2. Customer
IF OBJECT_ID(N'dbo.CUSTOMER', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CUSTOMER (
        CustomerId INT IDENTITY(1,1) PRIMARY KEY,
        FirstName NVARCHAR(50) NOT NULL,
        LastName NVARCHAR(50) NOT NULL,
        Email NVARCHAR(120) NOT NULL UNIQUE,
        Phone NVARCHAR(30) NULL,
        CreatedAt DATE NOT NULL DEFAULT (CONVERT(date, GETDATE()))
    );
END;
GO

-- 3. Passenger
IF OBJECT_ID(N'dbo.PASSENGER', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PASSENGER (
        PassengerId INT IDENTITY(1,1) PRIMARY KEY,
        FirstName NVARCHAR(50) NOT NULL,
        LastName NVARCHAR(50) NOT NULL,
        DateOfBirth DATE NOT NULL,
        Nationality NVARCHAR(50) NOT NULL,
        PassportNumber NVARCHAR(30) NULL
    );
END;
GO

-- 4. Flight (airline and route are kept here to keep the model simple)
IF OBJECT_ID(N'dbo.FLIGHT', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.FLIGHT (
        FlightId INT IDENTITY(1,1) PRIMARY KEY,
        AirlineName NVARCHAR(80) NOT NULL,
        FlightNumber NVARCHAR(20) NOT NULL,
        Origin NVARCHAR(80) NOT NULL,
        Destination NVARCHAR(80) NOT NULL,
        DestinationId INT NULL,
        DepartureTime DATETIME2 NOT NULL,
        ArrivalTime DATETIME2 NOT NULL,
        BasePrice DECIMAL(10,2) NOT NULL CHECK (BasePrice >= 0),
        AircraftType NVARCHAR(40) NOT NULL CONSTRAINT DF_FLIGHT_AircraftType DEFAULT N'Airbus A320',
        FlightStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_FLIGHT_FlightStatus DEFAULT N'Scheduled',
        SeatCapacity INT NOT NULL CONSTRAINT DF_FLIGHT_SeatCapacity DEFAULT 180,
        CONSTRAINT CK_FLIGHT_FlightStatus CHECK (FlightStatus IN (N'Scheduled', N'Boarding', N'Delayed', N'Cancelled', N'Completed')),
        CONSTRAINT CK_FLIGHT_SeatCapacity CHECK (SeatCapacity > 0),
        CONSTRAINT CK_FLIGHT_Times CHECK (ArrivalTime > DepartureTime)
    );
END;
GO

IF COL_LENGTH(N'dbo.FLIGHT', N'DestinationId') IS NULL
    ALTER TABLE dbo.FLIGHT ADD DestinationId INT NULL;
IF COL_LENGTH(N'dbo.FLIGHT', N'AircraftType') IS NULL
    ALTER TABLE dbo.FLIGHT ADD AircraftType NVARCHAR(40) NOT NULL CONSTRAINT DF_FLIGHT_AircraftType DEFAULT N'Airbus A320';
IF COL_LENGTH(N'dbo.FLIGHT', N'FlightStatus') IS NULL
    ALTER TABLE dbo.FLIGHT ADD FlightStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_FLIGHT_FlightStatus DEFAULT N'Scheduled';
IF COL_LENGTH(N'dbo.FLIGHT', N'SeatCapacity') IS NULL
    ALTER TABLE dbo.FLIGHT ADD SeatCapacity INT NOT NULL CONSTRAINT DF_FLIGHT_SeatCapacity DEFAULT 180;
GO
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = N'FK_FLIGHT_Destination')
    ALTER TABLE dbo.FLIGHT ADD CONSTRAINT FK_FLIGHT_Destination
        FOREIGN KEY (DestinationId) REFERENCES dbo.DESTINATION(DestinationId);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_FLIGHT_FlightStatus')
    ALTER TABLE dbo.FLIGHT ADD CONSTRAINT CK_FLIGHT_FlightStatus
        CHECK (FlightStatus IN (N'Scheduled', N'Boarding', N'Delayed', N'Cancelled', N'Completed'));
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_FLIGHT_SeatCapacity')
    ALTER TABLE dbo.FLIGHT ADD CONSTRAINT CK_FLIGHT_SeatCapacity CHECK (SeatCapacity > 0);
GO

-- 5. Hotel
IF OBJECT_ID(N'dbo.HOTEL', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HOTEL (
        HotelId INT IDENTITY(1,1) PRIMARY KEY,
        HotelName NVARCHAR(100) NOT NULL,
        City NVARCHAR(80) NOT NULL,
        Country NVARCHAR(80) NOT NULL,
        StarRating TINYINT NOT NULL CHECK (StarRating BETWEEN 1 AND 5),
        PricePerNight DECIMAL(10,2) NOT NULL CHECK (PricePerNight >= 0),
        AmenityCount INT NOT NULL DEFAULT 0 CHECK (AmenityCount >= 0),
        Address NVARCHAR(150) NOT NULL CONSTRAINT DF_HOTEL_Address DEFAULT N'Address not provided',
        ContactPhone NVARCHAR(30) NULL,
        BreakfastIncluded BIT NOT NULL CONSTRAINT DF_HOTEL_BreakfastIncluded DEFAULT 0
    );
END;
GO

-- Add the count column when upgrading an existing coursework database.
IF COL_LENGTH(N'dbo.HOTEL', N'AmenityCount') IS NULL
    ALTER TABLE dbo.HOTEL ADD AmenityCount INT NOT NULL
        CONSTRAINT DF_HOTEL_AmenityCount DEFAULT 0 CHECK (AmenityCount >= 0);
GO
IF COL_LENGTH(N'dbo.HOTEL', N'Address') IS NULL
    ALTER TABLE dbo.HOTEL ADD Address NVARCHAR(150) NOT NULL
        CONSTRAINT DF_HOTEL_Address DEFAULT N'Address not provided';
IF COL_LENGTH(N'dbo.HOTEL', N'ContactPhone') IS NULL
    ALTER TABLE dbo.HOTEL ADD ContactPhone NVARCHAR(30) NULL;
IF COL_LENGTH(N'dbo.HOTEL', N'BreakfastIncluded') IS NULL
    ALTER TABLE dbo.HOTEL ADD BreakfastIncluded BIT NOT NULL
        CONSTRAINT DF_HOTEL_BreakfastIncluded DEFAULT 0;
GO

-- 6-7. Amenity catalogue and bridge (second many-to-many relation).
IF OBJECT_ID(N'dbo.AMENITY', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AMENITY (
        AmenityId INT IDENTITY(1,1) PRIMARY KEY,
        AmenityName NVARCHAR(50) NOT NULL UNIQUE,
        Category NVARCHAR(30) NOT NULL
    );
END;
GO

IF OBJECT_ID(N'dbo.HOTEL_AMENITY', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HOTEL_AMENITY (
        HotelId INT NOT NULL,
        AmenityId INT NOT NULL,
        CONSTRAINT PK_HOTEL_AMENITY PRIMARY KEY (HotelId, AmenityId),
        CONSTRAINT FK_HA_Hotel FOREIGN KEY (HotelId) REFERENCES dbo.HOTEL(HotelId),
        CONSTRAINT FK_HA_Amenity FOREIGN KEY (AmenityId) REFERENCES dbo.AMENITY(AmenityId)
    );
END;
GO

-- 8. Booking
IF OBJECT_ID(N'dbo.BOOKING', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BOOKING (
        BookingId INT IDENTITY(1,1) PRIMARY KEY,
        CustomerId INT NOT NULL,
        FlightId INT NOT NULL,
        HotelId INT NULL,
        CurrencyId INT NOT NULL,
        BookingReference NVARCHAR(20) NOT NULL UNIQUE,
        BookingDate DATE NOT NULL DEFAULT (CONVERT(date, GETDATE())),
        DepartureDate DATE NOT NULL,
        ReturnDate DATE NOT NULL,
        BookingStatus NVARCHAR(20) NOT NULL DEFAULT N'PendingPayment',
        TotalAmount DECIMAL(10,2) NOT NULL DEFAULT 0,
        CONSTRAINT FK_BOOKING_Customer FOREIGN KEY (CustomerId) REFERENCES dbo.CUSTOMER(CustomerId),
        CONSTRAINT FK_BOOKING_Flight FOREIGN KEY (FlightId) REFERENCES dbo.FLIGHT(FlightId),
        CONSTRAINT FK_BOOKING_Hotel FOREIGN KEY (HotelId) REFERENCES dbo.HOTEL(HotelId),
        CONSTRAINT FK_BOOKING_Currency FOREIGN KEY (CurrencyId) REFERENCES dbo.CURRENCY(CurrencyId),
        CONSTRAINT CK_BOOKING_Dates CHECK (ReturnDate > DepartureDate),
        CONSTRAINT CK_BOOKING_Status CHECK (BookingStatus IN (N'PendingPayment', N'PartiallyPaid', N'Confirmed', N'Cancelled'))
    );
END;
GO

-- 9. Bridge table: lets one booking have several passengers, and each passenger
--    can be included in different bookings over time.
IF OBJECT_ID(N'dbo.BOOKING_PASSENGER', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BOOKING_PASSENGER (
        BookingId INT NOT NULL,
        PassengerId INT NOT NULL,
        PassengerRole NVARCHAR(20) NOT NULL DEFAULT N'Traveller',
        CONSTRAINT PK_BOOKING_PASSENGER PRIMARY KEY (BookingId, PassengerId),
        CONSTRAINT FK_BP_Booking FOREIGN KEY (BookingId) REFERENCES dbo.BOOKING(BookingId),
        CONSTRAINT FK_BP_Passenger FOREIGN KEY (PassengerId) REFERENCES dbo.PASSENGER(PassengerId)
    );
END;
GO

-- 10. Payment
IF OBJECT_ID(N'dbo.PAYMENT', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PAYMENT (
        PaymentId INT IDENTITY(1,1) PRIMARY KEY,
        BookingId INT NOT NULL,
        PaymentDate DATETIME2 NOT NULL DEFAULT (SYSDATETIME()),
        Amount DECIMAL(10,2) NOT NULL CHECK (Amount >= 0),
        PaymentMethod NVARCHAR(30) NOT NULL,
        PaymentStatus NVARCHAR(20) NOT NULL,
        TransactionReference NVARCHAR(50) NULL,
        PaymentProvider NVARCHAR(40) NOT NULL CONSTRAINT DF_PAYMENT_Provider DEFAULT N'eSkyPay',
        RefundAmount DECIMAL(10,2) NOT NULL CONSTRAINT DF_PAYMENT_RefundAmount DEFAULT 0,
        CONSTRAINT FK_PAYMENT_Booking FOREIGN KEY (BookingId) REFERENCES dbo.BOOKING(BookingId),
        CONSTRAINT CK_PAYMENT_Status CHECK (PaymentStatus IN (N'Succeeded', N'Failed', N'Refunded')),
        CONSTRAINT CK_PAYMENT_RefundAmount CHECK (RefundAmount >= 0)
    );
END;
GO

IF COL_LENGTH(N'dbo.PAYMENT', N'TransactionReference') IS NULL
    ALTER TABLE dbo.PAYMENT ADD TransactionReference NVARCHAR(50) NULL;
IF COL_LENGTH(N'dbo.PAYMENT', N'PaymentProvider') IS NULL
    ALTER TABLE dbo.PAYMENT ADD PaymentProvider NVARCHAR(40) NOT NULL
        CONSTRAINT DF_PAYMENT_Provider DEFAULT N'eSkyPay';
IF COL_LENGTH(N'dbo.PAYMENT', N'RefundAmount') IS NULL
    ALTER TABLE dbo.PAYMENT ADD RefundAmount DECIMAL(10,2) NOT NULL
        CONSTRAINT DF_PAYMENT_RefundAmount DEFAULT 0;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_PAYMENT_RefundAmount')
    ALTER TABLE dbo.PAYMENT ADD CONSTRAINT CK_PAYMENT_RefundAmount CHECK (RefundAmount >= 0);
GO

-- Function: count the amenities assigned to one hotel.
CREATE OR ALTER FUNCTION dbo.fn_HotelAmenityCount (@HotelId INT)
RETURNS INT
AS
BEGIN
    DECLARE @Count INT;
    SELECT @Count = COUNT(*) FROM dbo.HOTEL_AMENITY WHERE HotelId = @HotelId;
    RETURN COALESCE(@Count, 0);
END;
GO

-- Function: calculate a booking price from its flight and hotel.
CREATE OR ALTER FUNCTION dbo.fn_BookingTotal (@BookingId INT)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Total DECIMAL(10,2);

    SELECT @Total = (f.BasePrice +
        CASE WHEN b.HotelId IS NULL THEN 0
             ELSE h.PricePerNight * DATEDIFF(DAY, b.DepartureDate, b.ReturnDate)
        END) / NULLIF(c.ExchangeRateToEUR, 0)
    FROM dbo.BOOKING AS b
    JOIN dbo.FLIGHT AS f ON f.FlightId = b.FlightId
    LEFT JOIN dbo.HOTEL AS h ON h.HotelId = b.HotelId
    JOIN dbo.CURRENCY AS c ON c.CurrencyId = b.CurrencyId
    WHERE b.BookingId = @BookingId;

    RETURN COALESCE(@Total, 0);
END;
GO

-- Stored procedure: create one booking for one customer and one main passenger.
CREATE OR ALTER PROCEDURE dbo.usp_CreateBooking
    @CustomerId INT,
    @PassengerId INT,
    @FlightId INT,
    @HotelId INT,
    @CurrencyId INT,
    @BookingReference NVARCHAR(20),
    @DepartureDate DATE,
    @ReturnDate DATE,
    @BookingId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.BOOKING
        (CustomerId, FlightId, HotelId, CurrencyId, BookingReference,
         DepartureDate, ReturnDate, BookingStatus, TotalAmount)
    VALUES
        (@CustomerId, @FlightId, @HotelId, @CurrencyId, @BookingReference,
         @DepartureDate, @ReturnDate, N'PendingPayment', 0);

    SET @BookingId = CONVERT(INT, SCOPE_IDENTITY());

    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId)
    VALUES (@BookingId, @PassengerId);

    UPDATE dbo.BOOKING
    SET TotalAmount = dbo.fn_BookingTotal(@BookingId)
    WHERE BookingId = @BookingId;
END;
GO

-- Stored procedure: add an amenity to a hotel without creating a duplicate.
CREATE OR ALTER PROCEDURE dbo.usp_AddAmenityToHotel
    @HotelId INT,
    @AmenityId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (
        SELECT 1 FROM dbo.HOTEL_AMENITY
        WHERE HotelId = @HotelId AND AmenityId = @AmenityId
    )
        INSERT INTO dbo.HOTEL_AMENITY (HotelId, AmenityId)
        VALUES (@HotelId, @AmenityId);
END;
GO

-- Stored procedure: add a passenger to an existing booking.
CREATE OR ALTER PROCEDURE dbo.usp_AddPassengerToBooking
    @BookingId INT,
    @PassengerId INT,
    @PassengerRole NVARCHAR(20) = N'Traveller'
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (
        SELECT 1 FROM dbo.BOOKING_PASSENGER
        WHERE BookingId = @BookingId AND PassengerId = @PassengerId
    )
        INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId, PassengerRole)
        VALUES (@BookingId, @PassengerId, @PassengerRole);
END;
GO

-- Trigger: initialize total price when a booking is created.
CREATE OR ALTER TRIGGER dbo.trg_Booking_SetInitialTotal
ON dbo.BOOKING
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE b
    SET TotalAmount = dbo.fn_BookingTotal(b.BookingId)
    FROM dbo.BOOKING AS b
    JOIN inserted AS i ON i.BookingId = b.BookingId;
END;
GO

-- Trigger: maintain the amenity count shown on each hotel.
CREATE OR ALTER TRIGGER dbo.trg_HotelAmenity_UpdateCount
ON dbo.HOTEL_AMENITY
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH ChangedHotels AS (
        SELECT HotelId FROM inserted
        UNION
        SELECT HotelId FROM deleted
    )
    UPDATE h
    SET AmenityCount = dbo.fn_HotelAmenityCount(h.HotelId)
    FROM dbo.HOTEL AS h
    JOIN ChangedHotels AS c ON c.HotelId = h.HotelId;
END;
GO

-- Trigger: update booking status when a payment is added or changed.
CREATE OR ALTER TRIGGER dbo.trg_Payment_UpdateBookingStatus
ON dbo.PAYMENT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH ChangedBookings AS (
        SELECT BookingId FROM inserted
        UNION
        SELECT BookingId FROM deleted
    ), PaidTotals AS (
        SELECT p.BookingId,
               SUM(CASE WHEN p.PaymentStatus = N'Succeeded' THEN p.Amount
                        WHEN p.PaymentStatus = N'Refunded' THEN -CASE WHEN p.RefundAmount > 0 THEN p.RefundAmount ELSE p.Amount END
                        ELSE 0 END) AS PaidAmount
        FROM dbo.PAYMENT AS p
        JOIN ChangedBookings AS c ON c.BookingId = p.BookingId
        GROUP BY p.BookingId
    )
    UPDATE b
    SET BookingStatus = CASE
        WHEN b.BookingStatus = N'Cancelled' THEN N'Cancelled'
        WHEN COALESCE(p.PaidAmount, 0) >= b.TotalAmount THEN N'Confirmed'
        WHEN COALESCE(p.PaidAmount, 0) > 0 THEN N'PartiallyPaid'
        ELSE N'PendingPayment'
    END
    FROM dbo.BOOKING AS b
    JOIN ChangedBookings AS c ON c.BookingId = b.BookingId
    LEFT JOIN PaidTotals AS p ON p.BookingId = b.BookingId;
END;
GO

-- Sample data: run-safe inserts for twelve bookings and several payment outcomes.
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'EUR')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('EUR', N'Euro', 1.000000);
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'USD')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('USD', N'US Dollar', 0.920000);
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'GBP')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('GBP', N'British Pound', 1.170000);
IF NOT EXISTS (SELECT 1 FROM dbo.CURRENCY WHERE CurrencyCode = 'BGN')
    INSERT INTO dbo.CURRENCY (CurrencyCode, CurrencyName, ExchangeRateToEUR) VALUES ('BGN', N'Bulgarian Lev', 0.511292);

-- Example rates are for coursework reporting only; EUR is the common comparison currency.
UPDATE dbo.CURRENCY SET ExchangeRateToEUR = 1.000000 WHERE CurrencyCode = 'EUR';
UPDATE dbo.CURRENCY SET ExchangeRateToEUR = 0.920000 WHERE CurrencyCode = 'USD';
UPDATE dbo.CURRENCY SET ExchangeRateToEUR = 1.170000 WHERE CurrencyCode = 'GBP';
UPDATE dbo.CURRENCY SET ExchangeRateToEUR = 0.511292 WHERE CurrencyCode = 'BGN';

INSERT INTO dbo.DESTINATION (CityName, CountryName, CountryCode, AirportCode, Region)
SELECT v.CityName, v.CountryName, v.CountryCode, v.AirportCode, v.Region
FROM (VALUES
    (N'Rome', N'Italy', 'IT', 'FCO', N'Southern Europe'),
    (N'Paris', N'France', 'FR', 'CDG', N'Western Europe'),
    (N'London', N'United Kingdom', 'GB', 'LHR', N'Western Europe'),
    (N'Barcelona', N'Spain', 'ES', 'BCN', N'Southern Europe'),
    (N'Athens', N'Greece', 'GR', 'ATH', N'Southern Europe'),
    (N'Istanbul', N'Turkey', 'TR', 'IST', N'Western Asia'),
    (N'Vienna', N'Austria', 'AT', 'VIE', N'Central Europe'),
    (N'Prague', N'Czechia', 'CZ', 'PRG', N'Central Europe'),
    (N'Lisbon', N'Portugal', 'PT', 'LIS', N'Southern Europe'),
    (N'Berlin', N'Germany', 'DE', 'BER', N'Central Europe')
) AS v(CityName, CountryName, CountryCode, AirportCode, Region)
WHERE NOT EXISTS (SELECT 1 FROM dbo.DESTINATION d WHERE d.CityName = v.CityName);

IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email = N'maria@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Maria', N'Ivanova', N'maria@example.com', N'+359 888 100 101');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email = N'georgi@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Georgi', N'Petrov', N'georgi@example.com', N'+359 888 100 102');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email = N'elena@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Elena', N'Dimitrova', N'elena@example.com', N'+359 888 100 103');

IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email=N'nina@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Nina', N'Stoyanova', N'nina@example.com', N'+359 888 100 104');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email=N'petar@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Petar', N'Kolev', N'petar@example.com', N'+359 888 100 105');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email=N'sara@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Sara', N'Ivanova', N'sara@example.com', N'+359 888 100 106');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email=N'viktor@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Viktor', N'Nikolov', N'viktor@example.com', N'+359 888 100 107');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email=N'daria@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Daria', N'Georgieva', N'daria@example.com', N'+359 888 100 108');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email=N'alex@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Alex', N'Marinov', N'alex@example.com', N'+359 888 100 109');
IF NOT EXISTS (SELECT 1 FROM dbo.CUSTOMER WHERE Email=N'iva@example.com')
    INSERT INTO dbo.CUSTOMER (FirstName, LastName, Email, Phone) VALUES
    (N'Iva', N'Petrova', N'iva@example.com', N'+359 888 100 110');

IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber = N'BG100001')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Maria', N'Ivanova', '1998-04-12', N'Bulgarian', N'BG100001');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber = N'BG100002')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Georgi', N'Petrov', '1995-09-03', N'Bulgarian', N'BG100002');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber = N'BG100003')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Elena', N'Dimitrova', '2001-01-25', N'Bulgarian', N'BG100003');

IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber=N'BG100004')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Nina', N'Stoyanova', '1997-02-10', N'Bulgarian', N'BG100004');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber=N'BG100005')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Petar', N'Kolev', '1990-07-14', N'Bulgarian', N'BG100005');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber=N'BG100006')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Sara', N'Ivanova', '1999-11-02', N'Bulgarian', N'BG100006');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber=N'BG100007')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Viktor', N'Nikolov', '1994-05-21', N'Bulgarian', N'BG100007');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber=N'BG100008')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Daria', N'Georgieva', '2000-03-17', N'Bulgarian', N'BG100008');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber=N'BG100009')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Alex', N'Marinov', '1996-08-09', N'Bulgarian', N'BG100009');
IF NOT EXISTS (SELECT 1 FROM dbo.PASSENGER WHERE PassportNumber=N'BG100010')
    INSERT INTO dbo.PASSENGER (FirstName, LastName, DateOfBirth, Nationality, PassportNumber)
    VALUES (N'Iva', N'Petrova', '2002-12-30', N'Bulgarian', N'BG100010');

IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber = N'ES101')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES101', N'Sofia', N'Rome', '2027-05-10T08:00:00', '2027-05-10T09:30:00', 220.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber = N'ES202')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES202', N'Sofia', N'Paris', '2027-06-15T10:00:00', '2027-06-15T12:30:00', 280.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber = N'ES303')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES303', N'Sofia', N'London', '2027-07-01T07:30:00', '2027-07-01T09:45:00', 310.00);

IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber=N'ES404')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES404', N'Sofia', N'Barcelona', '2027-08-10T07:00:00', '2027-08-10T09:40:00', 250.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber=N'ES505')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES505', N'Sofia', N'Athens', '2027-08-20T08:10:00', '2027-08-20T10:00:00', 190.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber=N'ES606')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES606', N'Sofia', N'Istanbul', '2027-09-01T09:00:00', '2027-09-01T11:20:00', 240.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber=N'ES707')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES707', N'Sofia', N'Vienna', '2027-09-14T06:30:00', '2027-09-14T08:00:00', 205.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber=N'ES808')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES808', N'Sofia', N'Prague', '2027-10-05T07:15:00', '2027-10-05T09:00:00', 210.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber=N'ES909')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES909', N'Sofia', N'Lisbon', '2027-10-18T11:00:00', '2027-10-18T14:00:00', 225.00);
IF NOT EXISTS (SELECT 1 FROM dbo.FLIGHT WHERE FlightNumber=N'ES010')
    INSERT INTO dbo.FLIGHT (AirlineName, FlightNumber, Origin, Destination, DepartureTime, ArrivalTime, BasePrice)
    VALUES (N'eSky Demo Air', N'ES010', N'Sofia', N'Berlin', '2027-11-02T08:00:00', '2027-11-02T10:00:00', 230.00);

-- Link each flight to its destination and add simple operational flight details.
UPDATE f
SET DestinationId = d.DestinationId
FROM dbo.FLIGHT f
JOIN dbo.DESTINATION d ON d.CityName = f.Destination
WHERE f.DestinationId IS NULL;

UPDATE dbo.FLIGHT
SET AirlineName = CASE FlightNumber
        WHEN N'ES101' THEN N'Bulgaria Air' WHEN N'ES202' THEN N'Wizz Air'
        WHEN N'ES303' THEN N'Ryanair' WHEN N'ES404' THEN N'easyJet'
        WHEN N'ES505' THEN N'Bulgaria Air' WHEN N'ES606' THEN N'Turkish Airlines'
        WHEN N'ES707' THEN N'Austrian Airlines' WHEN N'ES808' THEN N'Ryanair'
        WHEN N'ES909' THEN N'easyJet' WHEN N'ES010' THEN N'Lufthansa' ELSE AirlineName END,
    AircraftType = CASE WHEN FlightNumber IN (N'ES101',N'ES505',N'ES707') THEN N'Airbus A320'
                        WHEN FlightNumber IN (N'ES202',N'ES404',N'ES808') THEN N'Airbus A321'
                        WHEN FlightNumber IN (N'ES303',N'ES010') THEN N'Boeing 737'
                        ELSE N'Boeing 737 MAX' END,
    FlightStatus = CASE WHEN FlightNumber IN (N'ES606',N'ES010') THEN N'Boarding'
                        WHEN FlightNumber = N'ES303' THEN N'Delayed'
                        WHEN FlightNumber = N'ES909' THEN N'Cancelled'
                        ELSE N'Scheduled' END,
    SeatCapacity = CASE WHEN FlightNumber = N'ES303' THEN 189
                        WHEN FlightNumber = N'ES606' THEN 220
                        WHEN FlightNumber = N'ES707' THEN 160
                        ELSE 180 END;

IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName = N'Roma Centro')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'Roma Centro', N'Rome', N'Italy', 4, 120.00);
IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName = N'Paris Lumiere')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'Paris Lumiere', N'Paris', N'France', 4, 150.00);
IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName = N'London Bridge Hotel')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'London Bridge Hotel', N'London', N'United Kingdom', 3, 170.00);

IF NOT EXISTS (SELECT 1 FROM dbo.AMENITY WHERE AmenityName=N'Wi-Fi')
    INSERT INTO dbo.AMENITY (AmenityName, Category) VALUES (N'Wi-Fi', N'Internet');
IF NOT EXISTS (SELECT 1 FROM dbo.AMENITY WHERE AmenityName=N'Breakfast')
    INSERT INTO dbo.AMENITY (AmenityName, Category) VALUES (N'Breakfast', N'Food');
IF NOT EXISTS (SELECT 1 FROM dbo.AMENITY WHERE AmenityName=N'Parking')
    INSERT INTO dbo.AMENITY (AmenityName, Category) VALUES (N'Parking', N'Transport');
IF NOT EXISTS (SELECT 1 FROM dbo.AMENITY WHERE AmenityName=N'Swimming pool')
    INSERT INTO dbo.AMENITY (AmenityName, Category) VALUES (N'Swimming pool', N'Recreation');
IF NOT EXISTS (SELECT 1 FROM dbo.AMENITY WHERE AmenityName=N'Air conditioning')
    INSERT INTO dbo.AMENITY (AmenityName, Category) VALUES (N'Air conditioning', N'Comfort');
IF NOT EXISTS (SELECT 1 FROM dbo.AMENITY WHERE AmenityName=N'Pet friendly')
    INSERT INTO dbo.AMENITY (AmenityName, Category) VALUES (N'Pet friendly', N'Policy');

-- Add five sample hotels to provide more destinations and prices.
IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName=N'Barcelona Beach')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'Barcelona Beach', N'Barcelona', N'Spain', 4, 110.00);
IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName=N'Athens View')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'Athens View', N'Athens', N'Greece', 3, 90.00);
IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName=N'Istanbul Bosphorus')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'Istanbul Bosphorus', N'Istanbul', N'Turkey', 5, 135.00);
IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName=N'Vienna Central')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'Vienna Central', N'Vienna', N'Austria', 4, 120.00);
IF NOT EXISTS (SELECT 1 FROM dbo.HOTEL WHERE HotelName=N'Prague Old Town')
    INSERT INTO dbo.HOTEL (HotelName, City, Country, StarRating, PricePerNight)
    VALUES (N'Prague Old Town', N'Prague', N'Czechia', 3, 100.00);

UPDATE dbo.HOTEL
SET Address = CASE HotelName
        WHEN N'Roma Centro' THEN N'Via Nazionale 18, Rome'
        WHEN N'Paris Lumiere' THEN N'Rue de Lyon 20, Paris'
        WHEN N'London Bridge Hotel' THEN N'Tooley Street 15, London'
        WHEN N'Barcelona Beach' THEN N'Passeig de Gracia 12, Barcelona'
        WHEN N'Athens View' THEN N'Ermou Street 9, Athens'
        WHEN N'Istanbul Bosphorus' THEN N'Istiklal Avenue 32, Istanbul'
        WHEN N'Vienna Central' THEN N'Kärntner Straße 8, Vienna'
        WHEN N'Prague Old Town' THEN N'Old Town Square 4, Prague'
        ELSE Address END,
    ContactPhone = CASE HotelName
        WHEN N'Roma Centro' THEN N'+39 06 1234 0001'
        WHEN N'Paris Lumiere' THEN N'+33 1 23 45 67 89'
        WHEN N'London Bridge Hotel' THEN N'+44 20 1234 5678'
        WHEN N'Barcelona Beach' THEN N'+34 93 123 45 67'
        WHEN N'Athens View' THEN N'+30 21 1234 5678'
        WHEN N'Istanbul Bosphorus' THEN N'+90 212 123 45 67'
        WHEN N'Vienna Central' THEN N'+43 1 123 4567'
        WHEN N'Prague Old Town' THEN N'+420 2 1234 5678'
        ELSE ContactPhone END,
    BreakfastIncluded = CASE WHEN StarRating >= 4 THEN 1 ELSE 0 END;

-- Each hotel can offer many amenities; an amenity can belong to many hotels.
INSERT INTO dbo.HOTEL_AMENITY (HotelId, AmenityId)
SELECT h.HotelId, a.AmenityId
FROM (VALUES
    (N'Roma Centro', N'Wi-Fi'), (N'Roma Centro', N'Breakfast'), (N'Roma Centro', N'Parking'), (N'Roma Centro', N'Air conditioning'),
    (N'Paris Lumiere', N'Wi-Fi'), (N'Paris Lumiere', N'Breakfast'), (N'Paris Lumiere', N'Air conditioning'),
    (N'London Bridge Hotel', N'Wi-Fi'), (N'London Bridge Hotel', N'Parking'), (N'London Bridge Hotel', N'Air conditioning'),
    (N'Barcelona Beach', N'Wi-Fi'), (N'Barcelona Beach', N'Swimming pool'), (N'Barcelona Beach', N'Breakfast'),
    (N'Athens View', N'Wi-Fi'), (N'Athens View', N'Breakfast'), (N'Athens View', N'Pet friendly'),
    (N'Istanbul Bosphorus', N'Wi-Fi'), (N'Istanbul Bosphorus', N'Swimming pool'), (N'Istanbul Bosphorus', N'Air conditioning'),
    (N'Vienna Central', N'Wi-Fi'), (N'Vienna Central', N'Parking'), (N'Vienna Central', N'Breakfast'),
    (N'Prague Old Town', N'Wi-Fi'), (N'Prague Old Town', N'Parking'), (N'Prague Old Town', N'Pet friendly')
) AS v(HotelName, AmenityName)
JOIN dbo.HOTEL AS h ON h.HotelName = v.HotelName
JOIN dbo.AMENITY AS a ON a.AmenityName = v.AmenityName
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.HOTEL_AMENITY AS ha
    WHERE ha.HotelId = h.HotelId AND ha.AmenityId = a.AmenityId
);

UPDATE h SET AmenityCount = dbo.fn_HotelAmenityCount(h.HotelId)
FROM dbo.HOTEL AS h;

DECLARE @EUR INT = (SELECT CurrencyId FROM dbo.CURRENCY WHERE CurrencyCode = 'EUR');
DECLARE @USD INT = (SELECT CurrencyId FROM dbo.CURRENCY WHERE CurrencyCode = 'USD');
DECLARE @GBP INT = (SELECT CurrencyId FROM dbo.CURRENCY WHERE CurrencyCode = 'GBP');
DECLARE @BGN INT = (SELECT CurrencyId FROM dbo.CURRENCY WHERE CurrencyCode = 'BGN');
DECLARE @Customer1 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email = N'maria@example.com');
DECLARE @Customer2 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email = N'georgi@example.com');
DECLARE @Customer3 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email = N'elena@example.com');
DECLARE @Customer4 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email=N'nina@example.com');
DECLARE @Customer5 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email=N'petar@example.com');
DECLARE @Customer6 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email=N'sara@example.com');
DECLARE @Customer7 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email=N'viktor@example.com');
DECLARE @Customer8 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email=N'daria@example.com');
DECLARE @Customer9 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email=N'alex@example.com');
DECLARE @Customer10 INT = (SELECT CustomerId FROM dbo.CUSTOMER WHERE Email=N'iva@example.com');
DECLARE @Passenger1 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber = N'BG100001');
DECLARE @Passenger2 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber = N'BG100002');
DECLARE @Passenger3 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber = N'BG100003');
DECLARE @Passenger4 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber=N'BG100004');
DECLARE @Passenger5 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber=N'BG100005');
DECLARE @Passenger6 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber=N'BG100006');
DECLARE @Passenger7 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber=N'BG100007');
DECLARE @Passenger8 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber=N'BG100008');
DECLARE @Passenger9 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber=N'BG100009');
DECLARE @Passenger10 INT = (SELECT PassengerId FROM dbo.PASSENGER WHERE PassportNumber=N'BG100010');
DECLARE @Flight1 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber = N'ES101');
DECLARE @Flight2 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber = N'ES202');
DECLARE @Flight3 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber = N'ES303');
DECLARE @Flight4 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber=N'ES404');
DECLARE @Flight5 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber=N'ES505');
DECLARE @Flight6 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber=N'ES606');
DECLARE @Flight7 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber=N'ES707');
DECLARE @Flight8 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber=N'ES808');
DECLARE @Flight9 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber=N'ES909');
DECLARE @Flight10 INT = (SELECT FlightId FROM dbo.FLIGHT WHERE FlightNumber=N'ES010');
DECLARE @Hotel1 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName = N'Roma Centro');
DECLARE @Hotel2 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName = N'Paris Lumiere');
DECLARE @Hotel3 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName = N'London Bridge Hotel');
DECLARE @Hotel4 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName=N'Barcelona Beach');
DECLARE @Hotel5 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName=N'Athens View');
DECLARE @Hotel6 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName=N'Istanbul Bosphorus');
DECLARE @Hotel7 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName=N'Vienna Central');
DECLARE @Hotel8 INT = (SELECT HotelId FROM dbo.HOTEL WHERE HotelName=N'Prague Old Town');

IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference = N'ESKY-2027-001')
BEGIN
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer1, @Flight1, @Hotel1, @EUR, N'ESKY-2027-001', '2027-05-10', '2027-05-13', 580.00);
END;
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference = N'ESKY-2027-002')
BEGIN
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer2, @Flight2, @Hotel2, @EUR, N'ESKY-2027-002', '2027-06-15', '2027-06-18', 730.00);
END;
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference = N'ESKY-2027-003')
BEGIN
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer3, @Flight3, @Hotel3, @EUR, N'ESKY-2027-003', '2027-07-01', '2027-07-04', 820.00);
END;
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-004')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer4, @Flight4, @Hotel4, @EUR, N'ESKY-2027-004', '2027-08-10', '2027-08-14', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-005')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer5, @Flight5, @Hotel5, @EUR, N'ESKY-2027-005', '2027-08-20', '2027-08-25', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-006')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer6, @Flight6, @Hotel6, @EUR, N'ESKY-2027-006', '2027-09-01', '2027-09-04', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-007')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer7, @Flight7, @Hotel7, @EUR, N'ESKY-2027-007', '2027-09-14', '2027-09-16', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-008')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer8, @Flight8, @Hotel8, @EUR, N'ESKY-2027-008', '2027-10-05', '2027-10-08', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-009')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, BookingStatus, TotalAmount)
    VALUES (@Customer9, @Flight9, NULL, @EUR, N'ESKY-2027-009', '2027-10-18', '2027-10-23', N'Cancelled', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-010')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer10, @Flight10, NULL, @EUR, N'ESKY-2027-010', '2027-11-02', '2027-11-04', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-011')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer4, @Flight2, @Hotel2, @EUR, N'ESKY-2027-011', '2027-06-15', '2027-06-17', 0);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-012')
    INSERT INTO dbo.BOOKING (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, DepartureDate, ReturnDate, TotalAmount)
    VALUES (@Customer1, @Flight6, @Hotel6, @EUR, N'ESKY-2027-012', '2027-09-01', '2027-09-04', 0);

-- Additional examples cover several currencies, booking dates and destinations.
INSERT INTO dbo.BOOKING
    (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, BookingDate, DepartureDate, ReturnDate, BookingStatus, TotalAmount)
SELECT c.CustomerId, f.FlightId, h.HotelId, cur.CurrencyId, v.BookingReference, v.BookingDate,
       v.DepartureDate, v.ReturnDate, N'PendingPayment', 0
FROM (VALUES
    (N'maria@example.com',   N'ES101', N'Roma Centro',          'USD', N'ESKY-2027-013', CONVERT(date,'2026-01-15'), CONVERT(date,'2027-05-10'), CONVERT(date,'2027-05-13')),
    (N'georgi@example.com',  N'ES202', N'Paris Lumiere',        'BGN', N'ESKY-2027-014', CONVERT(date,'2026-02-10'), CONVERT(date,'2027-06-15'), CONVERT(date,'2027-06-18')),
    (N'elena@example.com',   N'ES303', N'London Bridge Hotel',  'GBP', N'ESKY-2027-015', CONVERT(date,'2026-03-12'), CONVERT(date,'2027-07-01'), CONVERT(date,'2027-07-04')),
    (N'nina@example.com',    N'ES404', N'Barcelona Beach',      'USD', N'ESKY-2027-016', CONVERT(date,'2026-04-05'), CONVERT(date,'2027-08-10'), CONVERT(date,'2027-08-14')),
    (N'petar@example.com',   N'ES505', N'Athens View',          'BGN', N'ESKY-2027-017', CONVERT(date,'2026-05-18'), CONVERT(date,'2027-08-20'), CONVERT(date,'2027-08-25')),
    (N'sara@example.com',    N'ES606', N'Istanbul Bosphorus',   'GBP', N'ESKY-2027-018', CONVERT(date,'2026-06-03'), CONVERT(date,'2027-09-01'), CONVERT(date,'2027-09-04')),
    (N'viktor@example.com',  N'ES707', N'Vienna Central',       'USD', N'ESKY-2027-019', CONVERT(date,'2026-07-21'), CONVERT(date,'2027-09-14'), CONVERT(date,'2027-09-16')),
    (N'daria@example.com',   N'ES808', N'Prague Old Town',      'BGN', N'ESKY-2027-020', CONVERT(date,'2026-08-09'), CONVERT(date,'2027-10-05'), CONVERT(date,'2027-10-08')),
    (N'alex@example.com',    N'ES909', NULL,                    'GBP', N'ESKY-2027-021', CONVERT(date,'2026-09-02'), CONVERT(date,'2027-10-18'), CONVERT(date,'2027-10-23')),
    (N'iva@example.com',     N'ES010', NULL,                    'USD', N'ESKY-2027-022', CONVERT(date,'2026-10-11'), CONVERT(date,'2027-11-02'), CONVERT(date,'2027-11-04')),
    (N'maria@example.com',   N'ES202', N'Paris Lumiere',        'EUR', N'ESKY-2027-023', CONVERT(date,'2026-10-22'), CONVERT(date,'2027-06-15'), CONVERT(date,'2027-06-17')),
    (N'georgi@example.com',  N'ES606', NULL,                    'BGN', N'ESKY-2027-024', CONVERT(date,'2026-11-02'), CONVERT(date,'2027-09-01'), CONVERT(date,'2027-09-04'))
) AS v(CustomerEmail, FlightNumber, HotelName, CurrencyCode, BookingReference, BookingDate, DepartureDate, ReturnDate)
JOIN dbo.CUSTOMER c ON c.Email = v.CustomerEmail
JOIN dbo.FLIGHT f ON f.FlightNumber = v.FlightNumber
LEFT JOIN dbo.HOTEL h ON h.HotelName = v.HotelName
JOIN dbo.CURRENCY cur ON cur.CurrencyCode = v.CurrencyCode
WHERE NOT EXISTS (SELECT 1 FROM dbo.BOOKING b WHERE b.BookingReference = v.BookingReference);


DECLARE @Booking1 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference = N'ESKY-2027-001');
DECLARE @Booking2 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference = N'ESKY-2027-002');
DECLARE @Booking3 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference = N'ESKY-2027-003');
DECLARE @Booking4 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-004');
DECLARE @Booking5 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-005');
DECLARE @Booking6 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-006');
DECLARE @Booking7 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-007');
DECLARE @Booking8 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-008');
DECLARE @Booking9 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-009');
DECLARE @Booking10 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-010');
DECLARE @Booking11 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-011');
DECLARE @Booking12 INT = (SELECT BookingId FROM dbo.BOOKING WHERE BookingReference=N'ESKY-2027-012');

IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking1 AND PassengerId=@Passenger1)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking1, @Passenger1);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking2 AND PassengerId=@Passenger2)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking2, @Passenger2);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking3 AND PassengerId=@Passenger3)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking3, @Passenger3);

IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking4 AND PassengerId=@Passenger4)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking4, @Passenger4);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking5 AND PassengerId=@Passenger5)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking5, @Passenger5);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking6 AND PassengerId=@Passenger6)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking6, @Passenger6);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking7 AND PassengerId=@Passenger7)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking7, @Passenger7);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking8 AND PassengerId=@Passenger8)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking8, @Passenger8);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking9 AND PassengerId=@Passenger9)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking9, @Passenger9);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking10 AND PassengerId=@Passenger10)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking10, @Passenger10);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking11 AND PassengerId=@Passenger4)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking11, @Passenger4);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking11 AND PassengerId=@Passenger5)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking11, @Passenger5);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking12 AND PassengerId=@Passenger1)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking12, @Passenger1);
IF NOT EXISTS (SELECT 1 FROM dbo.BOOKING_PASSENGER WHERE BookingId=@Booking12 AND PassengerId=@Passenger3)
    INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId) VALUES (@Booking12, @Passenger3);

INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId, PassengerRole)
SELECT b.BookingId, p.PassengerId, N'Traveller'
FROM (VALUES
    (N'ESKY-2027-013', N'BG100004'), (N'ESKY-2027-014', N'BG100005'),
    (N'ESKY-2027-015', N'BG100006'), (N'ESKY-2027-016', N'BG100007'),
    (N'ESKY-2027-017', N'BG100008'), (N'ESKY-2027-018', N'BG100009'),
    (N'ESKY-2027-019', N'BG100010'), (N'ESKY-2027-020', N'BG100001'),
    (N'ESKY-2027-021', N'BG100002'), (N'ESKY-2027-022', N'BG100003'),
    (N'ESKY-2027-023', N'BG100004'), (N'ESKY-2027-023', N'BG100005'),
    (N'ESKY-2027-024', N'BG100001'), (N'ESKY-2027-024', N'BG100003')
) AS v(BookingReference, PassportNumber)
JOIN dbo.BOOKING b ON b.BookingReference = v.BookingReference
JOIN dbo.PASSENGER p ON p.PassportNumber = v.PassportNumber
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.BOOKING_PASSENGER bp
    WHERE bp.BookingId = b.BookingId AND bp.PassengerId = p.PassengerId
);

-- Refresh totals for all sample bookings after the complete seed data is present.
UPDATE b SET TotalAmount = dbo.fn_BookingTotal(b.BookingId)
FROM dbo.BOOKING AS b
WHERE b.BookingReference BETWEEN N'ESKY-2027-001' AND N'ESKY-2027-024';

IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking1 AND PaymentStatus=N'Succeeded')
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    VALUES (@Booking1, 580.00, N'Card', N'Succeeded');
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking2 AND PaymentStatus=N'Succeeded')
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    VALUES (@Booking2, 300.00, N'Card', N'Succeeded');
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking3 AND PaymentStatus=N'Failed')
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    VALUES (@Booking3, 820.00, N'Card', N'Failed');

IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking4)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    SELECT @Booking4, TotalAmount, N'Card', N'Succeeded' FROM dbo.BOOKING WHERE BookingId=@Booking4;
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking5)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    SELECT @Booking5, TotalAmount, N'PayPal', N'Succeeded' FROM dbo.BOOKING WHERE BookingId=@Booking5;
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking6)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    VALUES (@Booking6, 200.00, N'Card', N'Succeeded');
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking7)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    SELECT @Booking7, TotalAmount, N'Bank transfer', N'Succeeded' FROM dbo.BOOKING WHERE BookingId=@Booking7;
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking8)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    SELECT @Booking8, TotalAmount, N'Card', N'Failed' FROM dbo.BOOKING WHERE BookingId=@Booking8;
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking10)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    SELECT @Booking10, TotalAmount, N'PayPal', N'Succeeded' FROM dbo.BOOKING WHERE BookingId=@Booking10;
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking11)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    VALUES (@Booking11, 50.00, N'Card', N'Succeeded');
IF NOT EXISTS (SELECT 1 FROM dbo.PAYMENT WHERE BookingId=@Booking12)
    INSERT INTO dbo.PAYMENT (BookingId, Amount, PaymentMethod, PaymentStatus)
    SELECT @Booking12, TotalAmount, N'Bank transfer', N'Succeeded' FROM dbo.BOOKING WHERE BookingId=@Booking12;

INSERT INTO dbo.PAYMENT
    (BookingId, Amount, PaymentMethod, PaymentStatus, TransactionReference, PaymentProvider, RefundAmount)
SELECT b.BookingId,
       b.TotalAmount * v.AmountPercent,
       v.PaymentMethod,
       v.PaymentStatus,
       N'TXN-' + v.BookingReference,
       v.PaymentProvider,
       CASE WHEN v.PaymentStatus = N'Refunded' THEN b.TotalAmount * v.AmountPercent ELSE 0 END
FROM (VALUES
    (N'ESKY-2027-013', N'Succeeded', 1.00, N'Card', N'Stripe'),
    (N'ESKY-2027-014', N'Succeeded', 0.50, N'Card', N'ePay'),
    (N'ESKY-2027-015', N'Failed',    1.00, N'PayPal', N'PayPal'),
    (N'ESKY-2027-016', N'Succeeded', 1.00, N'Card', N'Stripe'),
    (N'ESKY-2027-017', N'Succeeded', 1.00, N'Bank transfer', N'Bank'),
    (N'ESKY-2027-018', N'Refunded',  1.00, N'Card', N'Stripe'),
    (N'ESKY-2027-019', N'Succeeded', 1.00, N'PayPal', N'PayPal'),
    (N'ESKY-2027-020', N'Succeeded', 0.50, N'Card', N'ePay'),
    (N'ESKY-2027-021', N'Failed',    1.00, N'Card', N'Stripe'),
    (N'ESKY-2027-022', N'Succeeded', 1.00, N'Bank transfer', N'Bank'),
    (N'ESKY-2027-023', N'Succeeded', 1.00, N'PayPal', N'PayPal')
) AS v(BookingReference, PaymentStatus, AmountPercent, PaymentMethod, PaymentProvider)
JOIN dbo.BOOKING b ON b.BookingReference = v.BookingReference
WHERE NOT EXISTS (SELECT 1 FROM dbo.PAYMENT p WHERE p.BookingId = b.BookingId);

-- Backfill payment details for the original sample payments.
UPDATE dbo.PAYMENT
SET TransactionReference = COALESCE(TransactionReference, N'TXN-ESKY-' + CONVERT(NVARCHAR(12), PaymentId)),
    PaymentProvider = CASE PaymentMethod WHEN N'PayPal' THEN N'PayPal'
                         WHEN N'Bank transfer' THEN N'Bank' ELSE N'Stripe' END,
    RefundAmount = CASE WHEN PaymentStatus = N'Refunded' AND RefundAmount = 0 THEN Amount ELSE RefundAmount END;
GO

-- Extra, repeatable sample records for Power BI.
-- These 24 bookings span every month of 2026 and diversify destinations,
-- currencies, passengers, payment methods and payment outcomes.
DECLARE @PowerBISample TABLE (
    BookingReference NVARCHAR(20) PRIMARY KEY,
    BookingDate DATE NOT NULL,
    CustomerEmail NVARCHAR(120) NOT NULL,
    FlightNumber NVARCHAR(20) NOT NULL,
    HotelName NVARCHAR(100) NULL,
    CurrencyCode CHAR(3) NOT NULL,
    Passenger1Passport NVARCHAR(20) NOT NULL,
    Passenger2Passport NVARCHAR(20) NULL,
    PaymentMethod NVARCHAR(30) NOT NULL,
    PaymentStatus NVARCHAR(20) NOT NULL,
    PaymentProvider NVARCHAR(40) NOT NULL,
    PaymentRatio DECIMAL(4,2) NOT NULL
);

INSERT INTO @PowerBISample VALUES
(N'ESKY-BI-2601-01','2026-01-05',N'maria@example.com',N'ES101',N'Roma Centro','EUR',N'BG100001',N'BG100002',N'Card',N'Succeeded',N'Stripe',1.00),
(N'ESKY-BI-2601-02','2026-01-20',N'georgi@example.com',N'ES202',N'Paris Lumiere','BGN',N'BG100003',N'BG100004',N'Card',N'Succeeded',N'eSkyPay',1.00),
(N'ESKY-BI-2602-01','2026-02-04',N'elena@example.com',N'ES303',N'London Bridge Hotel','GBP',N'BG100005',N'BG100006',N'PayPal',N'Succeeded',N'PayPal',1.00),
(N'ESKY-BI-2602-02','2026-02-19',N'nina@example.com',N'ES404',N'Barcelona Beach','EUR',N'BG100007',NULL,N'Card',N'Failed',N'Stripe',1.00),
(N'ESKY-BI-2603-01','2026-03-06',N'petar@example.com',N'ES505',N'Athens View','USD',N'BG100008',N'BG100009',N'Card',N'Succeeded',N'eSkyPay',1.00),
(N'ESKY-BI-2603-02','2026-03-21',N'sara@example.com',N'ES606',N'Istanbul Bosphorus','BGN',N'BG100010',NULL,N'Bank transfer',N'Succeeded',N'Stripe',1.00),
(N'ESKY-BI-2604-01','2026-04-05',N'viktor@example.com',N'ES707',N'Vienna Central','EUR',N'BG100001',N'BG100003',N'PayPal',N'Refunded',N'PayPal',1.00),
(N'ESKY-BI-2604-02','2026-04-20',N'daria@example.com',N'ES808',N'Prague Old Town','CZK',N'BG100002',NULL,N'Card',N'Succeeded',N'eSkyPay',1.00),
(N'ESKY-BI-2605-01','2026-05-05',N'alex@example.com',N'ES909',NULL,'CHF',N'BG100004',N'BG100005',N'DigitalWallet',N'Succeeded',N'Stripe',1.00),
(N'ESKY-BI-2605-02','2026-05-20',N'iva@example.com',N'ES010',NULL,'BGN',N'BG100006',NULL,N'Card',N'Failed',N'eSkyPay',1.00),
(N'ESKY-BI-2606-01','2026-06-04',N'maria@example.com',N'ES202',N'Paris Lumiere','BGN',N'BG100007',N'BG100008',N'PayPal',N'Succeeded',N'PayPal',0.50),
(N'ESKY-BI-2606-02','2026-06-19',N'georgi@example.com',N'ES303',N'London Bridge Hotel','GBP',N'BG100009',NULL,N'Card',N'Succeeded',N'Stripe',1.00),
(N'ESKY-BI-2607-01','2026-07-05',N'elena@example.com',N'ES404',N'Barcelona Beach','USD',N'BG100001',N'BG100005',N'DigitalWallet',N'Succeeded',N'eSkyPay',1.00),
(N'ESKY-BI-2607-02','2026-07-20',N'nina@example.com',N'ES505',N'Athens View','EUR',N'BG100002',NULL,N'Card',N'Succeeded',N'Stripe',1.00),
(N'ESKY-BI-2608-01','2026-08-05',N'petar@example.com',N'ES606',N'Istanbul Bosphorus','TRY',N'BG100003',N'BG100007',N'Card',N'Failed',N'eSkyPay',1.00),
(N'ESKY-BI-2608-02','2026-08-20',N'sara@example.com',N'ES707',N'Vienna Central','EUR',N'BG100004',NULL,N'PayPal',N'Succeeded',N'PayPal',1.00),
(N'ESKY-BI-2609-01','2026-09-04',N'viktor@example.com',N'ES808',N'Prague Old Town','CZK',N'BG100005',N'BG100009',N'Card',N'Refunded',N'Stripe',1.00),
(N'ESKY-BI-2609-02','2026-09-19',N'daria@example.com',N'ES909',NULL,'EUR',N'BG100006',NULL,N'DigitalWallet',N'Succeeded',N'eSkyPay',1.00),
(N'ESKY-BI-2610-01','2026-10-05',N'alex@example.com',N'ES010',NULL,'BGN',N'BG100007',N'BG100010',N'PayPal',N'Succeeded',N'PayPal',1.00),
(N'ESKY-BI-2610-02','2026-10-20',N'iva@example.com',N'ES101',N'Roma Centro','EUR',N'BG100008',NULL,N'Card',N'Succeeded',N'Stripe',1.00),
(N'ESKY-BI-2611-01','2026-11-05',N'maria@example.com',N'ES303',N'London Bridge Hotel','GBP',N'BG100009',N'BG100002',N'Card',N'Failed',N'eSkyPay',1.00),
(N'ESKY-BI-2611-02','2026-11-20',N'georgi@example.com',N'ES404',N'Barcelona Beach','PLN',N'BG100010',NULL,N'DigitalWallet',N'Succeeded',N'Stripe',1.00),
(N'ESKY-BI-2612-01','2026-12-05',N'elena@example.com',N'ES505',N'Athens View','USD',N'BG100001',N'BG100006',N'Card',N'Succeeded',N'eSkyPay',1.00),
(N'ESKY-BI-2612-02','2026-12-20',N'nina@example.com',N'ES606',N'Istanbul Bosphorus','TRY',N'BG100003',NULL,N'PayPal',N'Succeeded',N'PayPal',0.50);

-- Add bookings only when their reference is not already present.
INSERT INTO dbo.BOOKING
    (CustomerId, FlightId, HotelId, CurrencyId, BookingReference, BookingDate,
     DepartureDate, ReturnDate, BookingStatus, TotalAmount)
SELECT c.CustomerId, f.FlightId, h.HotelId, cur.CurrencyId, s.BookingReference, s.BookingDate,
       CONVERT(date, f.DepartureTime), DATEADD(DAY, 5, CONVERT(date, f.DepartureTime)),
       CASE WHEN s.PaymentStatus = N'Refunded' THEN N'Cancelled' ELSE N'PendingPayment' END, 0
FROM @PowerBISample AS s
JOIN dbo.CUSTOMER AS c ON c.Email = s.CustomerEmail
JOIN dbo.FLIGHT AS f ON f.FlightNumber = s.FlightNumber
LEFT JOIN dbo.HOTEL AS h ON h.HotelName = s.HotelName
JOIN dbo.CURRENCY AS cur ON cur.CurrencyCode = s.CurrencyCode
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.BOOKING AS b WHERE b.BookingReference = s.BookingReference
);

-- Link one or two passengers to each sample booking.
INSERT INTO dbo.BOOKING_PASSENGER (BookingId, PassengerId, PassengerRole)
SELECT b.BookingId, p.PassengerId, N'Lead'
FROM @PowerBISample AS s
JOIN dbo.BOOKING AS b ON b.BookingReference = s.BookingReference
JOIN dbo.PASSENGER AS p ON p.PassportNumber = s.Passenger1Passport
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.BOOKING_PASSENGER AS bp
    WHERE bp.BookingId = b.BookingId AND bp.PassengerId = p.PassengerId
)
UNION ALL
SELECT b.BookingId, p.PassengerId, N'Traveller'
FROM @PowerBISample AS s
JOIN dbo.BOOKING AS b ON b.BookingReference = s.BookingReference
JOIN dbo.PASSENGER AS p ON p.PassportNumber = s.Passenger2Passport
WHERE s.Passenger2Passport IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM dbo.BOOKING_PASSENGER AS bp
    WHERE bp.BookingId = b.BookingId AND bp.PassengerId = p.PassengerId
  );

-- Add one payment per sample booking; the payment trigger updates its status.
INSERT INTO dbo.PAYMENT
    (BookingId, PaymentDate, Amount, PaymentMethod, PaymentStatus,
     TransactionReference, PaymentProvider, RefundAmount)
SELECT b.BookingId, s.BookingDate,
       CONVERT(decimal(10,2), b.TotalAmount * s.PaymentRatio),
       s.PaymentMethod, s.PaymentStatus,
       N'BI-' + s.BookingReference, s.PaymentProvider,
       CASE WHEN s.PaymentStatus = N'Refunded' THEN b.TotalAmount ELSE 0 END
FROM @PowerBISample AS s
JOIN dbo.BOOKING AS b ON b.BookingReference = s.BookingReference
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.PAYMENT AS p WHERE p.BookingId = b.BookingId
);
-- Quick presentation queries
SELECT BookingReference, BookingStatus, TotalAmount FROM dbo.BOOKING ORDER BY BookingId;
SELECT HotelName, City, StarRating, AmenityCount FROM dbo.HOTEL ORDER BY HotelName;
SELECT CurrencyCode, CurrencyName, ExchangeRateToEUR FROM dbo.CURRENCY ORDER BY CurrencyCode;
SELECT CityName, CountryName, AirportCode, Region FROM dbo.DESTINATION ORDER BY CityName;
SELECT AirlineName, FlightNumber, Destination, AircraftType, FlightStatus, SeatCapacity FROM dbo.FLIGHT ORDER BY FlightNumber;
SELECT h.HotelName, a.AmenityName
FROM dbo.HOTEL_AMENITY AS ha
JOIN dbo.HOTEL AS h ON h.HotelId = ha.HotelId
JOIN dbo.AMENITY AS a ON a.AmenityId = ha.AmenityId
ORDER BY h.HotelName, a.AmenityName;
SELECT dbo.fn_BookingTotal(BookingId) AS CalculatedTotal, BookingReference FROM dbo.BOOKING ORDER BY BookingId;





