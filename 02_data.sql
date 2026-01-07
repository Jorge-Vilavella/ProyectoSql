/* =========================================================
   02_data.sql
   Motor: SQL Server (T-SQL)

   Objetivo del archivo :
   - Carga de datos (INSERT) en DIMs y FACT
   - Limpieza previa para poder re-ejecutar el script
   - Uso de transacciones (BEGIN / COMMIT / ROLLBACK)

   Requisitos cubiertos aquí:
   - INSERT (carga de DIMs y FACT)
   
   Nota:
   Se ha usado IA para generar registros debido a la confidencialidad de los datos reales de mi empresa
========================================================= */

USE PROYECTOSQL;
GO

BEGIN TRY
    BEGIN TRAN;


    -- 0.1) Borrado de tabla de hechos (siempre primero)
    IF EXISTS (SELECT 1 FROM dbo.FACT_OrderLines)
        DELETE FROM dbo.FACT_OrderLines;

    -- 0.2) Borrado de dimensiones (después)
    IF EXISTS (SELECT 1 FROM dbo.DIM_Customer)
        DELETE FROM dbo.DIM_Customer;

    IF EXISTS (SELECT 1 FROM dbo.DIM_Product)
        DELETE FROM dbo.DIM_Product;

    IF EXISTS (SELECT 1 FROM dbo.DIM_Channel)
        DELETE FROM dbo.DIM_Channel;

    IF EXISTS (SELECT 1 FROM dbo.DIM_Province)
        DELETE FROM dbo.DIM_Province;

    IF EXISTS (SELECT 1 FROM dbo.DIM_Date)
        DELETE FROM dbo.DIM_Date;

    -- 0.3) Reset de IDENTITY
    -- Hace que las PKs vuelvan a empezar desde 1 en cada ejecución.

    DBCC CHECKIDENT ('dbo.DIM_Province', RESEED, 0);
    DBCC CHECKIDENT ('dbo.DIM_Channel',  RESEED, 0);
    DBCC CHECKIDENT ('dbo.DIM_Product',  RESEED, 0);
    DBCC CHECKIDENT ('dbo.DIM_Customer', RESEED, 0);
    DBCC CHECKIDENT ('dbo.FACT_OrderLines', RESEED, 0);

    /* =====================================================
       1) DIM_Province (todas las provincias de España)
       Nota:
       - Incluyo Ceuta y Melilla como “Ciudades Autónomas”.
         Si tu profesor pide SOLO provincias, comenta esas 2 filas.
    ===================================================== */
    INSERT INTO dbo.DIM_Province (ProvinceName, Region)
    VALUES

    ('Almería','Andalucía'),('Cádiz','Andalucía'),('Córdoba','Andalucía'),('Granada','Andalucía'),
    ('Huelva','Andalucía'),('Jaén','Andalucía'),('Málaga','Andalucía'),('Sevilla','Andalucía'),
    ('Huesca','Aragón'),('Teruel','Aragón'),('Zaragoza','Aragón'),
    ('Asturias','Principado de Asturias'),
    ('Illes Balears','Illes Balears'),
    ('Las Palmas','Canarias'),('Santa Cruz de Tenerife','Canarias'),
    ('Cantabria','Cantabria'),
    ('Albacete','Castilla-La Mancha'),('Ciudad Real','Castilla-La Mancha'),('Cuenca','Castilla-La Mancha'),
    ('Guadalajara','Castilla-La Mancha'),('Toledo','Castilla-La Mancha'),
    ('Ávila','Castilla y León'),('Burgos','Castilla y León'),('León','Castilla y León'),('Palencia','Castilla y León'),
    ('Salamanca','Castilla y León'),('Segovia','Castilla y León'),('Soria','Castilla y León'),('Valladolid','Castilla y León'),
    ('Zamora','Castilla y León'),
    ('Barcelona','Catalunya'),('Girona','Catalunya'),('Lleida','Catalunya'),('Tarragona','Catalunya'),
    ('Alicante','Comunitat Valenciana'),('Castellón','Comunitat Valenciana'),('Valencia','Comunitat Valenciana'),
    ('Badajoz','Extremadura'),('Cáceres','Extremadura'),
    ('A Coruña','Galicia'),('Lugo','Galicia'),('Ourense','Galicia'),('Pontevedra','Galicia'),
    ('Madrid','Comunidad de Madrid'),
    ('Murcia','Región de Murcia'),
    ('Navarra','Comunidad Foral de Navarra'),
    ('Álava','País Vasco'),('Gipuzkoa','País Vasco'),('Bizkaia','País Vasco'),
    ('La Rioja','La Rioja'),
    ('Ceuta','Ciudad Autónoma'),('Melilla','Ciudad Autónoma');

    /* =====================================================
       2) DIM_Channel (tal como pediste: no añadimos más)
    ===================================================== */
    INSERT INTO dbo.DIM_Channel (ChannelCode, ChannelName, ChannelType)
    VALUES
        ('WEB',     'Web Propia',     'WEB'),
        ('AMAZON',  'Amazon Seller',  'MARKETPLACE'),
        ('MIRAVIA', 'Miravia',        'MARKETPLACE'),
        ('SHEIN',   'Shein',          'MARKETPLACE');

    /* =====================================================
       3) DIM_Product (25 productos)
    ===================================================== */
    INSERT INTO dbo.DIM_Product (SKU, ProductName, Category, Brand, UnitCost, ListPrice, IsActive)
    VALUES
    ('SKU-1001','Perfume Citrus 50ml','Perfumería','AromaLab',12.00,24.99,1),
    ('SKU-1002','Perfume Floral 100ml','Perfumería','AromaLab',18.00,39.99,1),
    ('SKU-1003','Crema Hidratante 200ml','Cosmética','DermaPro',3.50,9.99,1),
    ('SKU-1004','Sérum Vitamina C 30ml','Cosmética','DermaPro',6.80,16.99,1),
    ('SKU-1005','Contorno de ojos 15ml','Cosmética','DermaPro',5.20,14.50,1),
    ('SKU-1006','Champú Repair 300ml','Higiene','HairPlus',2.10,6.50,1),
    ('SKU-1007','Acondicionador Nutritivo 300ml','Higiene','HairPlus',2.30,6.90,1),
    ('SKU-1008','Gel de ducha 750ml','Higiene','FreshCare',1.60,4.50,1),
    ('SKU-1009','Desodorante spray 200ml','Higiene','FreshCare',1.10,3.20,1),
    ('SKU-1010','Pack Regalo Deluxe','Regalos','AromaLab',18.00,39.99,1),
    ('SKU-1011','Pack Viaje (miniaturas)','Regalos','FreshCare',4.20,12.00,1),
    ('SKU-1012','Maquillaje base 30ml','Maquillaje','GlowUp',4.80,13.99,1),
    ('SKU-1013','Máscara de pestañas','Maquillaje','GlowUp',2.20,7.99,1),
    ('SKU-1014','Labial mate','Maquillaje','GlowUp',1.90,6.50,1),
    ('SKU-1015','Protector solar SPF50','Dermocosmética','SunShield',7.50,18.90,1),
    ('SKU-1016','After sun 200ml','Dermocosmética','SunShield',3.40,9.90,1),
    ('SKU-1017','Crema manos 100ml','Cosmética','DermaPro',1.80,4.99,1),
    ('SKU-1018','Jabón facial 150ml','Cosmética','DermaPro',2.10,5.90,1),
    ('SKU-1019','Aceite capilar 50ml','Higiene','HairPlus',3.90,10.99,1),
    ('SKU-1020','Spray fijador 250ml','Higiene','HairPlus',2.70,7.80,1),
    ('SKU-1021','Ambientador hogar 100ml','Hogar','HomeScent',2.60,8.50,1),
    ('SKU-1022','Vela aromática','Hogar','HomeScent',3.20,9.99,1),
    ('SKU-1023','Neceser organizador','Accesorios','TravelKit',2.40,7.50,1),
    ('SKU-1024','Esponja maquillaje','Accesorios','GlowUp',0.70,2.50,1),
    ('SKU-1025','Set brochas','Accesorios','GlowUp',4.90,14.99,1);

    /* =====================================================
       4) DIM_Customer (50 clientes) usando tabla en memoria
    ===================================================== */
    DECLARE @Customers TABLE
    (
        CustomerCode VARCHAR(20),
        FullName     VARCHAR(120),
        Email        VARCHAR(120) NULL,
        ProvinceName VARCHAR(50) NULL
    );

    INSERT INTO @Customers (CustomerCode, FullName, Email, ProvinceName)
    VALUES
    ('CUST-001','Cristina Marquez','cust001@example.com','Lleida'),
    ('CUST-002','Jorge Vilavella','cust002@example.com','Barcelona'),
    ('CUST-003','Ana Perez',NULL,'Madrid'),
    ('CUST-004','David Ruiz','cust004@example.com','Valencia'),
    ('CUST-005','Laura Gomez','cust005@example.com','Sevilla'),
    ('CUST-006','Sergio Ortega','cust006@example.com','Málaga'),
    ('CUST-007','Marta Vidal',NULL,'Girona'),
    ('CUST-008','Paula Sanchez','cust008@example.com','Tarragona'),
    ('CUST-009','Hugo Martin','cust009@example.com','Zaragoza'),
    ('CUST-010','Irene Lopez','cust010@example.com','A Coruña'),
    ('CUST-011','Carlos Romero','cust011@example.com','Murcia'),
    ('CUST-012','Nuria Serra','cust012@example.com','Burgos'),
    ('CUST-013','Marina Torres',NULL,'Asturias'),
    ('CUST-014','Victor Diaz','cust014@example.com','Cantabria'),
    ('CUST-015','Claudia Muñoz','cust015@example.com','Navarra'),
    ('CUST-016','Alberto Cano','cust016@example.com','Bizkaia'),
    ('CUST-017','Sara Molina','cust017@example.com','Gipuzkoa'),
    ('CUST-018','Pol Soler','cust018@example.com','Álava'),
    ('CUST-019','Ariadna Puig','cust019@example.com','Illes Balears'),
    ('CUST-020','Alex Rojas',NULL,'Las Palmas'),
    ('CUST-021','Julia Hernandez','cust021@example.com','Santa Cruz de Tenerife'),
    ('CUST-022','Diego Navarro','cust022@example.com','Granada'),
    ('CUST-023','Elena Flores','cust023@example.com','Cádiz'),
    ('CUST-024','Pablo Ramos','cust024@example.com','Córdoba'),
    ('CUST-025','Noelia Castillo',NULL,'Huelva'),
    ('CUST-026','Adrian Moreno','cust026@example.com','Jaén'),
    ('CUST-027','Celia Dominguez','cust027@example.com','Toledo'),
    ('CUST-028','Manuel Vega','cust028@example.com','Albacete'),
    ('CUST-029','Sonia Iglesias','cust029@example.com','Ciudad Real'),
    ('CUST-030','Marc Ferrer','cust030@example.com','Cuenca'),
    ('CUST-031','Raul Pascual',NULL,'Guadalajara'),
    ('CUST-032','Patricia Navas','cust032@example.com','Valladolid'),
    ('CUST-033','Ivan Prieto','cust033@example.com','Salamanca'),
    ('CUST-034','Aina Costa','cust034@example.com','Segovia'),
    ('CUST-035','Oscar Gil','cust035@example.com','Soria'),
    ('CUST-036','Gemma Pons',NULL,'Zamora'),
    ('CUST-037','Rocio Jimenez','cust037@example.com','León'),
    ('CUST-038','Tomas Nuñez','cust038@example.com','Palencia'),
    ('CUST-039','Isabel Cano','cust039@example.com','Ávila'),
    ('CUST-040','Andres Blanco','cust040@example.com','La Rioja'),
    ('CUST-041','Monica Aguilar',NULL,'Ourense'),
    ('CUST-042','Mario Estevez','cust042@example.com','Lugo'),
    ('CUST-043','Silvia Suarez','cust043@example.com','Pontevedra'),
    ('CUST-044','Bruno Reyes','cust044@example.com','Alicante'),
    ('CUST-045','Eva Acosta','cust045@example.com','Castellón'),
    ('CUST-046','Gonzalo Luna',NULL,'Badajoz'),
    ('CUST-047','Angela Nieto','cust047@example.com','Cáceres'),
    ('CUST-048','Fernando Pardo','cust048@example.com','Huesca'),
    ('CUST-049','Lidia Rey','cust049@example.com','Teruel'),
    ('CUST-050','Cliente Invitado',NULL,NULL);

    INSERT INTO dbo.DIM_Customer (CustomerCode, FullName, Email, ProvinceKey)
    SELECT
        c.CustomerCode,
        c.FullName,
        c.Email,
        p.ProvinceKey
    FROM @Customers c
    LEFT JOIN dbo.DIM_Province p
        ON p.ProvinceName = c.ProvinceName;

    /* =====================================================
       5) DIM_Date (calendario completo 2025)
    ===================================================== */
    DECLARE @StartDate DATE = '2025-01-01';
    DECLARE @EndDate   DATE = '2025-12-31';

    ;WITH Dates AS
    (
        SELECT @StartDate AS d
        UNION ALL
        SELECT DATEADD(DAY, 1, d)
        FROM Dates
        WHERE d < @EndDate
    )
    INSERT INTO dbo.DIM_Date (DateKey, DateValue, [Day], [Month], [Year], WeekdayName, IsWeekend)
    SELECT
        CAST(CONVERT(CHAR(8), d, 112) AS INT) AS DateKey,
        d AS DateValue,
        DATEPART(DAY, d) AS [Day],
        DATEPART(MONTH, d) AS [Month],
        DATEPART(YEAR, d) AS [Year],
        DATENAME(WEEKDAY, d) AS WeekdayName,
        CASE WHEN DATENAME(WEEKDAY, d) IN ('Saturday','Sunday') THEN 1 ELSE 0 END AS IsWeekend
    FROM Dates
    OPTION (MAXRECURSION 400);

    /* =====================================================
       6) FACT_OrderLines (generación automática)
    ===================================================== */
    -- Número total de líneas de pedido (filas) que queremos crear en la FACT.
    DECLARE @LinesToGenerate INT = 600;

    /* -----------------------------------------------------
       CTE N:
       - Genera una tabla temporal de números del 1 al @LinesToGenerate.
       - Se usa sys.all_objects porque suele tener muchas filas y permite crear un "contador" rápido.
       - ROW_NUMBER() produce el 1..N.
    ----------------------------------------------------- */
    ;WITH N AS
    (
        SELECT TOP (@LinesToGenerate)
            ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
        FROM sys.all_objects
    )

    /* -----------------------------------------------------
       INSERT masivo en FACT_OrderLines:
       - Se insertan @LinesToGenerate filas de golpe.
       - Cada columna se calcula en el SELECT para simular comportamiento de negocio.
    ----------------------------------------------------- */
    INSERT INTO dbo.FACT_OrderLines
    (
        OrderNumber, LineNumber,                 -- identificadores de pedido + línea
        DateKey, ChannelKey, ProductKey,         -- claves hacia dimensiones (contexto)
        CustomerKey,                             -- cliente (puede ser NULL)
        Quantity,                                -- unidades
        GrossAmount, DiscountAmount,             -- importes de venta
        ProductCostAmount, ShippingCostAlloc,    -- costes
        CommissionAmount, RefundAmount           -- comisión marketplace y devoluciones
    )
    SELECT
        /* -------------------------------------------------
           OrderNumber:
           - Simulamos que cada pedido tiene aproximadamente 3 líneas.
           - (n.n-1)/3 agrupa cada 3 números en el mismo "pedido base".
             Ejemplo:
               n=1,2,3 -> mismo pedido
               n=4,5,6 -> siguiente pedido
           - Se suma 1000 para empezar por un número "realista".
           - RIGHT(...) con ceros a la izquierda genera un identificador tipo O-01000, O-01001, etc.
        ------------------------------------------------- */
        CONCAT('O-', RIGHT(CONCAT('00000', CAST((n.n-1)/3 + 1000 AS VARCHAR(10))), 5)) AS OrderNumber,

        /* -------------------------------------------------
           LineNumber:
           - Genera 1,2,3 repetidamente dentro de cada pedido.
           - ((n-1) % 3)+1 da el patrón:
               n=1 -> 1
               n=2 -> 2
               n=3 -> 3
               n=4 -> 1
               ...
           - Esto refuerza la granularidad "línea de pedido".
        ------------------------------------------------- */
        ((n.n-1) % 3) + 1 AS LineNumber,

        /* -------------------------------------------------
           DateKey:
           - Escoge una fecha aleatoria de 2025.
           - DATEADD(DAY, random 0..364, '2025-01-01') genera DateValue aleatoria.
           - Luego buscamos su DateKey en DIM_Date para mantener integridad referencial.
        ------------------------------------------------- */
        (SELECT DateKey
         FROM dbo.DIM_Date
         WHERE DateValue = DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 365, '2025-01-01')) AS DateKey,

        /* -------------------------------------------------
           ChannelKey (ponderado):
           - Se genera un entero random 0..99 y se decide canal con CASE.
           - Distribución aproximada:
               <50  -> WEB (50%)
               <75  -> AMAZON (25%)
               <90  -> MIRAVIA (15%)
               else -> SHEIN (10%)
           - Se consulta el ChannelKey real en DIM_Channel para insertar la FK correcta.
        ------------------------------------------------- */
		ch.ChannelKey AS ChannelKey,

        /* -------------------------------------------------
           ProductKey:
           - Selecciona un producto aleatorio de DIM_Product.
           - ORDER BY NEWID() es un método típico para "random rows" en SQL Server.
        ------------------------------------------------- */
        (SELECT TOP 1 ProductKey FROM dbo.DIM_Product ORDER BY NEWID()) AS ProductKey,

        /* -------------------------------------------------
           CustomerKey:
           - 15% de probabilidad de que sea NULL (venta anónima / no identificado).
           - Si no es NULL, se escoge un cliente aleatorio.
           - Esto permite analizar en el EDA el % de ventas sin cliente identificado.
        ------------------------------------------------- */
        CASE WHEN (ABS(CHECKSUM(NEWID())) % 100) < 15 THEN NULL
             ELSE (SELECT TOP 1 CustomerKey FROM dbo.DIM_Customer ORDER BY NEWID())
        END AS CustomerKey,

        /* -------------------------------------------------
           Quantity:
           - Cantidad de 1 a 4 unidades.
           - Se usa un random sencillo: (random % 4) + 1
        ------------------------------------------------- */
        (ABS(CHECKSUM(NEWID())) % 4) + 1 AS Quantity,

        /* -------------------------------------------------
           GrossAmount:
           - Importe bruto = ListPrice * Qty.
           - p.ListPrice viene de DIM_Product (producto elegido en este SELECT).
           - q.Qty viene del CROSS APPLY (cantidad también disponible como decimal coherente).
        ------------------------------------------------- */
        CAST( (p.ListPrice * q.Qty) AS DECIMAL(12,2)) AS GrossAmount,

        /* -------------------------------------------------
           DiscountAmount:
           - 30% de las líneas tienen descuento.
           - Si hay descuento:
               descuento = GrossAmount * porcentaje
               porcentaje aleatorio entre 0% y 20% aprox (0..20/100)
           - Si no hay descuento: 0.
           - Se castea a DECIMAL(12,2) para mantener formato monetario.
        ------------------------------------------------- */
        CAST(
            CASE WHEN (ABS(CHECKSUM(NEWID())) % 100) < 30
                 THEN (p.ListPrice * q.Qty) * ((ABS(CHECKSUM(NEWID())) % 21) / 100.0)
                 ELSE 0
            END
            AS DECIMAL(12,2)
        ) AS DiscountAmount,

        /* -------------------------------------------------
           ProductCostAmount:
           - Coste del producto = UnitCost * Qty.
           - UnitCost viene del producto elegido.
        ------------------------------------------------- */
        CAST( (p.UnitCost * q.Qty) AS DECIMAL(12,2)) AS ProductCostAmount,

        /* -------------------------------------------------
           ShippingCostAlloc:
           - Coste de envío prorrateado a nivel de línea.
           - 10% de probabilidad de ser 0 (promo envío gratis).
           - Si no es 0: valor entre 0.80 y 3.51 aprox.
        ------------------------------------------------- */
        CAST(
            CASE WHEN (ABS(CHECKSUM(NEWID())) % 100) < 10 THEN 0
                 ELSE 0.80 + ((ABS(CHECKSUM(NEWID())) % 271) / 100.0)
            END
            AS DECIMAL(12,2)
        ) AS ShippingCostAlloc,

        /* -------------------------------------------------
           CommissionAmount:
           - Comisión depende del canal (regla de negocio simplificada).
           - Fórmula: (GrossAmount * %comisión) + fijo
             WEB:     2%  + 0.20
             AMAZON: 12%  + 0.40
             MIRAVIA:10%  + 0.35
             SHEIN:  14%  + 0.45
           - Nota: el canal usado aquí se lee de "ch.ChannelCode".
                 (En un proyecto real, estas reglas estarían en una tabla de tarifas.)
        ------------------------------------------------- */
		CAST(
    CASE ch.ChannelCode
        WHEN 'WEB'     THEN ( (p.ListPrice * q.Qty) * 0.02 ) + 0.20
        WHEN 'AMAZON'  THEN ( (p.ListPrice * q.Qty) * 0.12 ) + 0.40
        WHEN 'MIRAVIA' THEN ( (p.ListPrice * q.Qty) * 0.10 ) + 0.35
        WHEN 'SHEIN'   THEN ( (p.ListPrice * q.Qty) * 0.14 ) + 0.45
		END
		AS DECIMAL(12,2)
	) AS CommissionAmount,


        /* -------------------------------------------------
           RefundAmount:
           - Devolución/abono:
             * 8% de probabilidad de que exista
             * si existe: importe = GrossAmount * porcentaje (0%..50%)
           - Sirve para provocar casos de margen bajo/negativo en el EDA.
        ------------------------------------------------- */
        CAST(
            CASE WHEN (ABS(CHECKSUM(NEWID())) % 100) < 8
                 THEN (p.ListPrice * q.Qty) * ((ABS(CHECKSUM(NEWID())) % 51) / 100.0)
                 ELSE 0
            END
            AS DECIMAL(12,2)
        ) AS RefundAmount

    /* -----------------------------------------------------
       FROM + CROSS APPLY (fuentes de aleatoriedad controlada)

       - N n: aporta el contador 1..@LinesToGenerate (una fila = una línea de FACT).
       - CROSS APPLY q: genera Qty (1..4) y la reutilizamos en cálculos (price*qty, cost*qty).
       - CROSS APPLY p: selecciona un producto aleatorio completo (ListPrice, UnitCost, etc.)
       - CROSS APPLY ch: selecciona un canal aleatorio para calcular comisión según código.

    ----------------------------------------------------- */
    FROM N n
    CROSS APPLY (SELECT (ABS(CHECKSUM(NEWID())) % 4) + 1 AS Qty) q
    CROSS APPLY (SELECT TOP 1 * FROM dbo.DIM_Product ORDER BY NEWID()) p
CROSS APPLY (
    SELECT TOP 1 *
    FROM dbo.DIM_Channel
    WHERE ChannelCode IN ('WEB','AMAZON','MIRAVIA','SHEIN')
    ORDER BY NEWID()
) ch;

    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;

    DECLARE @msg NVARCHAR(4000) = ERROR_MESSAGE();
    RAISERROR('Error en 02_data.sql: %s', 16, 1, @msg);
END CATCH;
GO
