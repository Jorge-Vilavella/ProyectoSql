/* =========================================================
   01_schema.sql  (PARTE 1)
   Motor: SQL Server (T-SQL)
   Modelo lógico: Esquema en estrella
     - tabla de HECHOS: FACT_OrderLines (líneas de pedido/venta)
     - tablas de DIMENSIÓN: DIM_Date, DIM_Province, DIM_Channel, DIM_Product, DIM_Customer

   Objetivo de este script:
   - Construir el ESQUEMA (tablas + PK/FK + constraints) de forma coherente e íntegra.
   - Permitir un EDA posterior centrado en márgenes (ventas netas - costes - comisiones - devoluciones).
   - script ejecutable "desde cero" (DROP condicional) sin errores.

========================================================= */

-----------------------------------------------------------
-- 0) Crear BD (opcional).
--    - DB_ID() comprueba si existe una base de datos con ese nombre.
--    - Si NO existe, la creamos. Esto facilita ejecutar el proyecto en cualquier máquina.
--    - Si ya tienes la BD creada, podrías comentar este bloque.
-----------------------------------------------------------
IF DB_ID('PROYECTOSQL') IS NULL
BEGIN
    CREATE DATABASE PROYECTOSQL;
END
GO
USE PROYECTOSQL;
GO

-----------------------------------------------------------
-- 1) DROP seguro (para poder ejecutar el script "desde cero")
--    - OBJECT_ID(..., 'U') busca tablas de usuario. Si existen, se eliminan.
--    - Se dropea en orden inverso a las dependencias:
--        1) FACT (tiene FKs a DIMs) primero
--        2) DIMs después
--      Así evitamos errores por claves foráneas al borrar.
-----------------------------------------------------------
IF OBJECT_ID('dbo.FACT_OrderLines', 'U') IS NOT NULL DROP TABLE dbo.FACT_OrderLines;
IF OBJECT_ID('dbo.DIM_Customer', 'U')   IS NOT NULL DROP TABLE dbo.DIM_Customer;
IF OBJECT_ID('dbo.DIM_Product', 'U')    IS NOT NULL DROP TABLE dbo.DIM_Product;
IF OBJECT_ID('dbo.DIM_Channel', 'U')    IS NOT NULL DROP TABLE dbo.DIM_Channel;
IF OBJECT_ID('dbo.DIM_Province', 'U')   IS NOT NULL DROP TABLE dbo.DIM_Province;
IF OBJECT_ID('dbo.DIM_Date', 'U')       IS NOT NULL DROP TABLE dbo.DIM_Date;
GO

/* =========================================================
   2) DIM_Date (Dimensión de tiempo / calendario)
   Qué representa:
   - Una fila por fecha de calendario (granularidad diaria).
   - Se usa para análisis temporales: por día, mes, año, fin de semana, etc.

   Decisiones de diseño:
   - DateKey (INT) como PK: suele usarse en modelos analíticos por rendimiento en JOINs.
     Formato recomendado: yyyymmdd (ej: 20250107).
   - DateValue (DATE) con UNIQUE: asegura que una fecha no aparezca dos veces.
   - CHECK constraints: validan rangos de día/mes/año y mejoran integridad del dato.
   - DEFAULT(IsWeekend=0): si no se informa, se considera laborable por defecto.
========================================================= */
CREATE TABLE dbo.DIM_Date
(
    DateKey      INT         NOT NULL,   -- PK técnica en formato yyyymmdd, p.ej. 20250107
    DateValue    DATE        NOT NULL,    -- fecha real para mostrar/reporting
    [Day]        TINYINT     NOT NULL CHECK ([Day] BETWEEN 1 AND 31),      -- integridad: día válido
    [Month]      TINYINT     NOT NULL CHECK ([Month] BETWEEN 1 AND 12),    -- integridad: mes válido
    [Year]       SMALLINT    NOT NULL CHECK ([Year] BETWEEN 2000 AND 2100),-- integridad: rango razonable
    WeekdayName  VARCHAR(10) NOT NULL,    -- nombre del día (útil en reporting)
    IsWeekend    BIT         NOT NULL DEFAULT(0), -- flag para segmentar comportamiento fin de semana                                                      

    -- PK: garantiza unicidad y permite que FACT referencie la fecha de forma eficiente.
    CONSTRAINT PK_DIM_Date PRIMARY KEY (DateKey),

    -- UNIQUE: evita duplicidad de fechas (integridad y normalización).
    CONSTRAINT UQ_DIM_Date_DateValue UNIQUE (DateValue)
);
GO

/* =========================================================
   3) DIM_Province (Dimensión geográfica)
   Qué representa:
   - Catálogo de provincias y su región/comunidad.
   - Se separa para no repetir textos en clientes y permitir consistencia.

   Justificación de normalización:
   - Provincia/Región es información repetible en muchas ventas/clientes.
   - Al modelarla como dimensión:
       * se reduce redundancia
       * se evita que aparezcan variantes ("Lérida", "Lleida", "LLEIDA"...)
       * se habilita análisis geográfico con integridad referencial

   Decisiones:
   - ProvinceKey IDENTITY como PK técnica: simplifica FKs y acelera joins.
   - ProvinceName UNIQUE: una provincia no puede existir dos veces.
========================================================= */
CREATE TABLE dbo.DIM_Province
(
    ProvinceKey   INT IDENTITY(1,1) NOT NULL, -- PK autoincremental
    ProvinceName  VARCHAR(50) NOT NULL,       -- nombre provincia (atributo descriptivo)
    Region        VARCHAR(50) NOT NULL,       -- región/comunidad (atributo descriptivo)

    CONSTRAINT PK_DIM_Province PRIMARY KEY (ProvinceKey),
    CONSTRAINT UQ_DIM_Province UNIQUE (ProvinceName)
);
GO

/* =========================================================
   4) DIM_Channel (Dimensión de canal / marketplace)
   Qué representa:
   - Dónde se produce la venta: WEB propia, Amazon, Miravia, Shein, etc.

   Relevancia para el caso de uso:
   - El margen real depende fuertemente del canal por:
       * comisiones distintas
       * políticas de devolución distintas
       * costes operativos distintos
   - Separar el canal como dimensión permite análisis comparativo entre marketplaces.

   Constraints:
   - ChannelCode UNIQUE: evita duplicados de códigos (clave natural de negocio).
   - CHECK en ChannelType: limita valores y evita errores de tipado.
   - DEFAULT('MARKETPLACE'): si no se informa, asumimos marketplace (caso más habitual).
========================================================= */
CREATE TABLE dbo.DIM_Channel
(
    ChannelKey    INT IDENTITY(1,1) NOT NULL, -- PK
    ChannelCode   VARCHAR(20) NOT NULL,       -- clave natural: "WEB", "AMAZON", "MIRAVIA"...
    ChannelName   VARCHAR(80) NOT NULL,       -- nombre descriptivo para reporting
    ChannelType   VARCHAR(20) NOT NULL DEFAULT('MARKETPLACE')
        CHECK (ChannelType IN ('WEB','MARKETPLACE','RETAIL')), -- integridad: lista cerrada

    CONSTRAINT PK_DIM_Channel PRIMARY KEY (ChannelKey),
    CONSTRAINT UQ_DIM_Channel_Code UNIQUE (ChannelCode)
);
GO

/* =========================================================
   5) DIM_Product (Dimensión de producto)
   Qué representa:
   - Catálogo de productos (atributos relativamente estables):
       SKU, nombre, categoría, marca, coste, PVP, activo...

   Justificación de normalización:
   - Los atributos del producto se reutilizan en muchas líneas de pedido.
   - Guardarlos como dimensión evita repetirlos en cada venta y permite análisis por
     categoría/marca sin duplicidades.

   Constraints:
   - SKU UNIQUE: evita duplicar productos.
   - CHECK (UnitCost >= 0) y CHECK (ListPrice >= 0): integridad básica.
   - Se podría usar una regla extra para quitar incoherencias entre el coste y el precio de venta
     CHECK (ListPrice >= UnitCost): regla típica (precio >= coste) pero en mi caso no aplica.
   - DEFAULT(IsActive=1): por defecto el producto está activo.
========================================================= */
CREATE TABLE dbo.DIM_Product
(
    ProductKey    INT IDENTITY(1,1) NOT NULL,  -- PK
    SKU           VARCHAR(30)  NOT NULL,       -- clave natural (negocio)
    ProductName   VARCHAR(150) NOT NULL,       -- descripción
    Category      VARCHAR(60)  NOT NULL,       -- para segmentar ventas por categoría
    Brand         VARCHAR(60)  NOT NULL,       -- para segmentar ventas por marca
    UnitCost      DECIMAL(10,2) NOT NULL CHECK (UnitCost >= 0),  -- coste unitario >= 0
    ListPrice     DECIMAL(10,2) NOT NULL CHECK (ListPrice >= 0), -- PVP >= 0
    IsActive      BIT NOT NULL DEFAULT(1),     -- estado del producto

    CONSTRAINT PK_DIM_Product PRIMARY KEY (ProductKey),
    CONSTRAINT UQ_DIM_Product_SKU UNIQUE (SKU),
    
);
GO

/* =========================================================
   6) DIM_Customer (Dimensión de cliente)
   Qué representa:
   - Datos maestros del cliente (si existe identificación del comprador):
       código, nombre, email, provincia, fecha de alta...

   Decisiones:
   - CustomerCode UNIQUE: identificador CRM/negocio.
   - ProvinceKey como FK: habilita análisis geográfico de comportamiento de compra.
     Se permite NULL porque en ventas online puede no conocerse la provincia.
   - Email UNIQUE:
       * admite NULL (no siempre se conoce)
       * pero si existe, no se puede repetir (evita duplicados evidentes)
   - CreatedAt DEFAULT(GETDATE()):
       * registra fecha de alta automáticamente
       * útil para cohortes/antigüedad del cliente
========================================================= */
CREATE TABLE dbo.DIM_Customer
(
    CustomerKey   INT IDENTITY(1,1) NOT NULL, -- PK
    CustomerCode  VARCHAR(20)  NOT NULL,      -- clave natural CRM
    FullName      VARCHAR(120) NOT NULL,      -- nombre cliente
    Email         VARCHAR(120) NULL,          -- puede ser NULL si no se captura
    ProvinceKey   INT          NULL,          -- NULL si no se conoce la provincia del cliente
    CreatedAt     DATE         NOT NULL DEFAULT(GETDATE()), -- alta automática

    CONSTRAINT PK_DIM_Customer PRIMARY KEY (CustomerKey),
    CONSTRAINT UQ_DIM_Customer_Code UNIQUE (CustomerCode),
    

    -- FK: garantiza integridad (si hay provincia, debe existir en DIM_Province).
    CONSTRAINT FK_DIM_Customer_Province FOREIGN KEY (ProvinceKey)
        REFERENCES dbo.DIM_Province(ProvinceKey)
);
--permite que varios correos sean NULL como si fueran cuentas invitado
CREATE UNIQUE INDEX UX_DIM_Customer_Email_NotNull
ON dbo.DIM_Customer (Email)
WHERE Email IS NOT NULL;
GO

/* =========================================================
   7) FACT_OrderLines (Tabla de HECHOS)
   Qué representa:
   - Evento central del modelo: la venta a nivel de línea de pedido.
   - Granularidad:
       1 fila = 1 producto vendido dentro de un pedido (OrderNumber + LineNumber)

   Por qué esta granularidad:
   - Permite análisis detallado por producto/categoría y cálculo de margen real.
   - Permite detectar incidencias (líneas con margen negativo, devoluciones, etc.).

   Claves:
   - SalesLineKey (IDENTITY) como PK (facilita integridad y joins).
   - (OrderNumber, LineNumber) UNIQUE:
       * clave natural del evento (cada línea de pedido debe ser única)
       * evita duplicar líneas accidentalmente

   Constraints y calidad de datos:
   - CHECKs para evitar cantidades <= 0 y valores negativos de importes/costes.
   - DEFAULT(0) en importes que a veces no aplican (descuentos, comisiones, etc.)
     para evitar NULLs y simplificar agregaciones.
   - CustomerKey NULL:
       * algunas ventas no tienen cliente identificado (ventas anónimas)

   Columnas calculadas (Computed columns):
   - NetSalesAmount = GrossAmount - DiscountAmount
   - RealMarginAmount = NetSales - costes (producto + envío + comisiones + devoluciones)
   - PERSISTED:
       * se almacena el resultado físicamente
       * mejora rendimiento en consultas y evita recalcular en cada SELECT
========================================================= */
CREATE TABLE dbo.FACT_OrderLines
(
    SalesLineKey       BIGINT IDENTITY(1,1) NOT NULL, -- PK para la tabla de hechos

    OrderNumber        VARCHAR(30) NOT NULL, -- identificador del pedido (negocio)
    LineNumber         INT NOT NULL CHECK (LineNumber > 0), -- número de línea dentro del pedido

    -- FKs hacia dimensiones (contexto del hecho)
    DateKey            INT NOT NULL, -- cuándo ocurre (DIM_Date)
    ChannelKey         INT NOT NULL, -- dónde se vende (DIM_Channel)
    ProductKey         INT NOT NULL, -- qué se vende (DIM_Product)
    CustomerKey        INT NULL,     -- quién compra (DIM_Customer). NULL si no identificado

    -- Métrica base: unidades vendidas
    Quantity           INT NOT NULL CHECK (Quantity > 0),

    -- Importes base (ventas)
    GrossAmount        DECIMAL(12,2) NOT NULL CHECK (GrossAmount >= 0),  -- precio*qty antes descuentos
    DiscountAmount     DECIMAL(12,2) NOT NULL DEFAULT(0) CHECK (DiscountAmount >= 0), -- descuentos (si no hay, 0)
    NetSalesAmount     AS (GrossAmount - DiscountAmount) PERSISTED, -- venta neta calculada

    -- Costes asociados para margen real
    ProductCostAmount  DECIMAL(12,2) NOT NULL CHECK (ProductCostAmount >= 0), -- coste mercancía (coste unitario*qty)
    ShippingCostAlloc  DECIMAL(12,2) NOT NULL DEFAULT(0) CHECK (ShippingCostAlloc >= 0), -- coste envío prorrateado
    CommissionAmount   DECIMAL(12,2) NOT NULL DEFAULT(0) CHECK (CommissionAmount >= 0),  -- comisión marketplace/pago
    RefundAmount       DECIMAL(12,2) NOT NULL DEFAULT(0) CHECK (RefundAmount >= 0),      -- devoluciones/abonos

    -- Métrica objetivo: margen real (neto - costes)
    RealMarginAmount   AS (
        (GrossAmount - DiscountAmount)
        - ProductCostAmount
        - ShippingCostAlloc
        - CommissionAmount
        - RefundAmount
    ) PERSISTED,

    -- PK: identificador único de la fila de hechos
    CONSTRAINT PK_FACT_OrderLines PRIMARY KEY (SalesLineKey),

    -- UNIQUE: garantiza que no hay dos filas para la misma línea de pedido
    CONSTRAINT UQ_FACT_OrderLines_OrderLine UNIQUE (OrderNumber, LineNumber),

    -- FKs: integridad referencial con dimensiones (la venta no puede apuntar a dimensiones inexistentes)
    CONSTRAINT FK_FACT_OrderLines_Date FOREIGN KEY (DateKey)
        REFERENCES dbo.DIM_Date(DateKey),
    CONSTRAINT FK_FACT_OrderLines_Channel FOREIGN KEY (ChannelKey)
        REFERENCES dbo.DIM_Channel(ChannelKey),
    CONSTRAINT FK_FACT_OrderLines_Product FOREIGN KEY (ProductKey)
        REFERENCES dbo.DIM_Product(ProductKey),
    CONSTRAINT FK_FACT_OrderLines_Customer FOREIGN KEY (CustomerKey)
        REFERENCES dbo.DIM_Customer(CustomerKey)
);
GO

/* =========================================================
   8) Índice para rendimiento 
   Objetivo:
   - Optimizar las consultas analíticas típicas (EDA / dashboards) que filtran por:
       * rango de fechas (DateKey)
       * canal de venta (ChannelKey)
   - INCLUDE añade columnas medidas para que muchas consultas se resuelvan
     sin tener que leer toda la tabla (covering index).
========================================================= */
CREATE INDEX IX_FACT_OrderLines_DateChannel
ON dbo.FACT_OrderLines (DateKey, ChannelKey)
INCLUDE (ProductKey, Quantity, GrossAmount, DiscountAmount, ProductCostAmount,
         ShippingCostAlloc, CommissionAmount, RefundAmount);
GO
