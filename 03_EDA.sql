/* =========================================================
   03_eda.sql
   Motor: SQL Server (T-SQL)

   Enfoque del EDA:
   - Eje 1: CANALES (WEB vs marketplaces) -> fees, devoluciones, margen %
   - Eje 2: PRODUCTO/CATEGORÍA -> rentabilidad, mix, catálogo

========================================================= */

USE PROYECTOSQL;
GO
/* =========================================================
   0) Sanity checks 
   Insight (qué mide):
   - Valida que las tablas tienen datos y que el pipeline 01+02 se ejecutó.
   Insight (qué buscar):
   - Dimensiones con 0 filas o FACT vacía -> no tiene sentido seguir con EDA.
   Decisión:
   - Si falla, revisar 02_data.sql antes de analizar.
========================================================= */
SELECT
    (SELECT COUNT(*) FROM dbo.DIM_Date)    AS Filas_DIM_Fecha,
    (SELECT COUNT(*) FROM dbo.Province)    AS Filas_Provincia,
    (SELECT COUNT(*) FROM dbo.Channel)     AS Filas_Canal,
    (SELECT COUNT(*) FROM dbo.Product)     AS Filas_Producto,
    (SELECT COUNT(*) FROM dbo.Customer)    AS Filas_Cliente,
    (SELECT COUNT(*) FROM dbo.OrderLines)  AS Filas_LineasPedido;
GO


/* =========================================================
   1) Muestra enriquecida de líneas 
   Insight (qué mide):
   - Auditoría de granularidad (1 fila = 1 línea) y desglose del margen real.
   Insight (qué buscar):
   - Que Channel/Product/Date siempre estén presentes (INNER JOIN).
   - Que Customer/Province puedan ser NULL (LEFT JOIN).
   Decisión:
   - Sirve para explicar el modelo y depurar datos.
========================================================= */
SELECT TOP 50
    f.OrderNumber,
    f.LineNumber,
    d.DateValue,
    ch.ChannelCode,
    p.SKU,
    p.Category,
    p.Brand,
    c.CustomerCode,
    pr.ProvinceName,
    f.Quantity,
    f.GrossAmount,
    f.DiscountAmount,
    f.NetSalesAmount,
    f.ProductCostAmount,
    f.ShippingCostAlloc,
    f.CommissionAmount,
    f.RefundAmount,
    f.RealMarginAmount
FROM dbo.OrderLines f
INNER JOIN dbo.DIM_Date d      ON d.DateKey = f.DateKey
INNER JOIN dbo.Channel ch  ON ch.ChannelKey = f.ChannelKey
INNER JOIN dbo.Product p   ON p.ProductKey = f.ProductKey
LEFT  JOIN dbo.Customer c  ON c.CustomerKey = f.CustomerKey
LEFT  JOIN dbo.Province pr ON pr.ProvinceKey = c.ProvinceKey
ORDER BY d.DateValue DESC, f.OrderNumber, f.LineNumber;
GO


/* =========================================================
   2) KPI global 
   Insight (qué mide):
   - Foto global del negocio: NetSales, costes, fees, devoluciones y margen real (%).
   Insight (qué buscar):
   - Real_Margin_Pct: si es bajo, el problema suele estar en fees/refunds/discounts.
   Decisión:
   - Define el benchmark para comparar canales/categorías.
========================================================= */
SELECT
    COUNT(*) AS Num_Lineas,
    COUNT(DISTINCT f.OrderNumber) AS Num_Pedidos,
    SUM(f.Quantity) AS Unidades_Vendidas,
    SUM(f.GrossAmount) AS Ventas_Brutas,
    SUM(f.DiscountAmount) AS Total_Descuentos,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.ProductCostAmount) AS Costo_Producto,
    SUM(f.ShippingCostAlloc) AS Costo_EnvioProrrateado,
    SUM(f.CommissionAmount) AS Fees_Comisiones,
    SUM(f.RefundAmount) AS Devoluciones,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f;
GO


/* =========================================================
   3) Evolución diaria
   Insight (qué mide):
   - Evolución diaria de pedidos, ventas y margen.
   Insight (qué buscar):
   - Picos de NetSales sin incremento proporcional de margen.
   - Días con margen negativo (posibles devoluciones o campañas agresivas).
   Decisión:
   - Detectar estacionalidad y fechas problemáticas para ajustar estrategia.
========================================================= */
SELECT
    d.DateValue,
    COUNT(DISTINCT f.OrderNumber) AS Pedidos,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
INNER JOIN dbo.DIM_Date d ON d.DateKey = f.DateKey
GROUP BY d.DateValue
ORDER BY d.DateValue;
GO


/* =========================================================
   4) Evolución mensual 
   Insight (qué mide):
   - Tendencias mensuales y comparación entre periodos.
   Insight (qué buscar):
   - Meses con aumento de descuentos/fees que empeoran RealMarginPct.
   Decisión:
   - Planificación de campañas y forecasting de margen.
========================================================= */
SELECT
    d.[Year],
    d.[Month],
    COUNT(DISTINCT f.OrderNumber) AS Pedidos,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.CommissionAmount) AS Comisiones,
    SUM(f.RefundAmount) AS Devoluciones,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
INNER JOIN dbo.DIM_Date d ON d.DateKey = f.DateKey
GROUP BY d.[Year], d.[Month]
ORDER BY d.[Year], d.[Month];
GO


/* =========================================================
   5) Margen acumulado 
   Insight (qué mide):
   - Progresión acumulada del beneficio real a lo largo del año.
   Insight (qué buscar):
   - Tramos donde el acumulado se estanca o cae (devoluciones/fees/descuentos).
   Decisión:
   - Evaluar si el negocio “crece” en beneficio o solo en volumen.
========================================================= */
SELECT
    d.DateValue,
    SUM(f.RealMarginAmount) AS Margen_Diario,
    SUM(SUM(f.RealMarginAmount)) OVER (ORDER BY d.DateValue) AS Margen_Acumulado
FROM dbo.OrderLines f
INNER JOIN dbo.DIM_Date d ON d.DateKey = f.DateKey
GROUP BY d.DateValue
ORDER BY d.DateValue;
GO


/* =========================================================
   6) EJE CANAL: rendimiento por canal
   Insight (qué mide):
   - Comparación de canales: ventas netas vs fees/refunds vs margen%.
   Insight (qué buscar):
   - Canales con NetSales alto pero RealMarginPct bajo -> “volumen no rentable”.
   Decisión:
   - Potenciar canal con mayor margen% y revisar tarifas/precios en el resto.
========================================================= */
SELECT
    ch.ChannelCode,
    ch.ChannelType,
    COUNT(DISTINCT f.OrderNumber) AS Pedidos,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.CommissionAmount) AS Comisiones,
    SUM(f.RefundAmount) AS Devoluciones,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct,
    CASE
        WHEN SUM(f.NetSalesAmount)=0 THEN 'SIN VENTAS'
        WHEN (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount)) < 0 THEN 'ALERTA: NEGATIVO'
        WHEN (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount)) < 0.10 THEN 'REVISAR: BAJO'
        WHEN (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount)) < 0.25 THEN 'ACEPTABLE'
        ELSE 'TOP'
    END AS Etiqueta_Decision
FROM dbo.OrderLines f
INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
GROUP BY ch.ChannelCode, ch.ChannelType
ORDER BY Margen_Real_Pct DESC;
GO


/* =========================================================
   7) Canales “caros” por % comisión
   Insight (qué mide):
   - Peso de comisiones por canal y comparación contra media global.
   Insight (qué buscar):
   - CommissionPct >> GlobalCommissionPct => canal con fee agresiva.
   Decisión:
   - Subir precios en ese canal, negociar fees o limitar catálogo allí.
========================================================= */
SELECT
    ch.ChannelCode,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.CommissionAmount) AS Comisiones,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.CommissionAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Porc_Comision,
    (SELECT CAST(
        CASE WHEN SUM(NetSalesAmount)=0 THEN 0
             ELSE (SUM(CommissionAmount)/SUM(NetSalesAmount))*100
        END
     AS DECIMAL(10,2))
     FROM dbo.OrderLines) AS Porc_Comision_Global
FROM dbo.OrderLines f
INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
GROUP BY ch.ChannelCode
ORDER BY Porc_Comision DESC;
GO


/* =========================================================
   8) Peso de devoluciones por canal
   Insight (qué mide):
   - % de devoluciones como indicador de calidad o fricción logística.
   Insight (qué buscar):
   - RefundPct alto en un canal => problema de expectativas/entrega/calidad.
   Decisión:
   - Revisar política de devoluciones, fichas de producto o logística por canal.
========================================================= */
SELECT
    ch.ChannelCode,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.RefundAmount) AS Devoluciones,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RefundAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Porc_Devolucion
FROM dbo.OrderLines f
INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
GROUP BY ch.ChannelCode
ORDER BY Porc_Devolucion DESC;
GO


/* =========================================================
   9) Distribución de margen a nivel de línea
   Insight (qué mide):
   - Dispersión real del margen (outliers y líneas negativas).
   Insight (qué buscar):
   - Líneas con margen negativo -> suelen combinar: comisiones + envío + devolución.
   Decisión:
   - Identificar patrones para revisar pricing o costes por canal/categoría.
========================================================= */
SELECT
    f.SalesLineKey,
    d.DateValue,
    ch.ChannelCode,
    p.Category,
    p.SKU,
    f.OrderNumber,
    f.LineNumber,
    f.NetSalesAmount,
    f.RealMarginAmount,
    CAST(
        CASE WHEN f.NetSalesAmount=0 THEN 0
             ELSE (f.RealMarginAmount / f.NetSalesAmount) * 100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
INNER JOIN dbo.DIM_Date d      ON d.DateKey = f.DateKey
INNER JOIN dbo.Channel ch  ON ch.ChannelKey = f.ChannelKey
INNER JOIN dbo.Product p   ON p.ProductKey = f.ProductKey
ORDER BY Margen_Real_Pct;
GO


/* =========================================================
   10) EJE PRODUCTO/CATEGORÍA: rendimiento por categoría + share margen
   Insight (qué mide):
   - Rentabilidad por categoría y contribución al margen total.
   Insight (qué buscar):
   - Categorías con share de margen alto => core del negocio.
   - Categorías con margen bajo/negativo => “drag” a revisar.
   Decisión:
   - Priorizar catálogo y campañas en categorías rentables.
========================================================= */
SELECT
    p.Category,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct,
    CAST(
        CASE WHEN SUM(SUM(f.RealMarginAmount)) OVER () = 0 THEN 0
             ELSE (SUM(f.RealMarginAmount) / SUM(SUM(f.RealMarginAmount)) OVER ()) * 100
        END
    AS DECIMAL(10,2)) AS Porc_Aporte_Margen_Total
FROM dbo.OrderLines f
INNER JOIN dbo.Product p ON p.ProductKey = f.ProductKey
GROUP BY p.Category
ORDER BY Margen_Real DESC;
GO


/* =========================================================
   11) Top 10 productos por margen
   Insight (qué mide):
   - Productos “estrella” que generan margen total.
   Insight (qué buscar):
   - Alto RealMargin con RealMarginPct saludable.
   Decisión:
   - Potenciar stock, marketing y visibilidad de estos SKUs.
========================================================= */
SELECT TOP 10
    p.SKU, p.ProductName, p.Category, p.Brand,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
INNER JOIN dbo.Product p ON p.ProductKey = f.ProductKey
GROUP BY p.SKU, p.ProductName, p.Category, p.Brand
ORDER BY Margen_Real DESC;
GO


/* =========================================================
   12) Bottom 10 productos por margen
   Insight (qué mide):
   - Productos “problema” que restan margen.
   Insight (qué buscar):
   - RealMargin negativo o margen% muy bajo.
   Decisión:
   - Subir precio, bajar coste, limitar canal o retirar SKU.
========================================================= */
SELECT TOP 10
    p.SKU, p.ProductName, p.Category, p.Brand,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
INNER JOIN dbo.Product p ON p.ProductKey = f.ProductKey
GROUP BY p.SKU, p.ProductName, p.Category, p.Brand
ORDER BY Margen_Real ASC;
GO


/* =========================================================
   13) Cruce CANAL x CATEGORÍA
   Insight (qué mide):
   - Rentabilidad cruzada: misma categoría se comporta distinto por canal.
   Insight (qué buscar):
   - Categorías “OK” en WEB pero “BAJO/ALERTA” en marketplace (o viceversa).
   Decisión:
   - Diseñar catálogo específico por canal (mix óptimo).
========================================================= */
SELECT
    ch.ChannelCode,
    p.Category,
    COUNT(DISTINCT f.OrderNumber) AS Pedidos,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.CommissionAmount) AS Comisiones,
    SUM(f.RefundAmount) AS Devoluciones,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct,
    CASE
        WHEN SUM(f.NetSalesAmount)=0 THEN 'SIN VENTAS'
        WHEN (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount)) < 0 THEN 'ALERTA'
        WHEN (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount)) < 0.10 THEN 'BAJO'
        ELSE 'OK'
    END AS Etiqueta
FROM dbo.OrderLines f
INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
INNER JOIN dbo.Product p  ON p.ProductKey = f.ProductKey
GROUP BY ch.ChannelCode, p.Category
ORDER BY ch.ChannelCode, Margen_Real DESC;
GO


/* =========================================================
   14) Ranking de productos por canal
   Insight (qué mide):
   - “Mejores productos por canal” (catálogo recomendado por marketplace).
   Insight (qué buscar):
   - Top 5 SKUs por canal según margen (no solo ventas).
   Decisión:
   - Ajustar surtido por canal con enfoque en rentabilidad.
========================================================= */
;WITH ProdChannelAgg AS
(
    SELECT
        ch.ChannelCode,
        p.SKU,
        p.ProductName,
        p.Category,
        SUM(f.NetSalesAmount) AS Ventas_Netas,
        SUM(f.RealMarginAmount) AS Margen_Real
    FROM dbo.OrderLines f
    INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
    INNER JOIN dbo.Product p  ON p.ProductKey = f.ProductKey
    GROUP BY ch.ChannelCode, p.SKU, p.ProductName, p.Category
),
WithPct AS
(
    SELECT
        *,
        CAST(CASE WHEN Ventas_Netas=0 THEN 0 ELSE (Margen_Real/Ventas_Netas)*100 END AS DECIMAL(10,2)) AS Margen_Real_Pct
    FROM ProdChannelAgg
),
Ranked AS
(
    SELECT
        *,
        DENSE_RANK() OVER (PARTITION BY ChannelCode ORDER BY Margen_Real_Pct DESC) AS RankInChannel
    FROM WithPct
)
SELECT
    ChannelCode,
    RankInChannel,
    SKU,
    ProductName,
    Category,
    Ventas_Netas,
    Margen_Real,
    Margen_Real_Pct
FROM Ranked
WHERE RankInChannel <= 5
ORDER BY ChannelCode, RankInChannel;
GO


/* =========================================================
   15) Calidad de dato: ventas identificadas vs anónimas
   Insight (qué mide):
   - % de pedidos sin cliente identificado (CustomerKey NULL).
   Insight (qué buscar):
   - Si ANONIMO es alto, se pierde capacidad de CRM/segmentación.
   Decisión:
   - Incentivar registro, mejorar captura de datos o fidelización.
========================================================= */
SELECT
    CASE WHEN f.CustomerKey IS NULL THEN 'ANONIMO' ELSE 'IDENTIFICADO' END AS Estado_Cliente,
    COUNT(DISTINCT f.OrderNumber) AS Pedidos,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
GROUP BY CASE WHEN f.CustomerKey IS NULL THEN 'ANONIMO' ELSE 'IDENTIFICADO' END
ORDER BY Pedidos DESC;
GO


/* =========================================================
   16) Provincia x Canal
   Insight (qué mide):
   - Diferencias geográficas por canal (útil para logística/marketing).
   Insight (qué buscar):
   - Provincias con margen bajo en un canal concreto (posible coste envío).
   Decisión:
   - Ajustar logística/promos regionales o segmentación de campañas.
========================================================= */
SELECT
    pr.Region,
    pr.ProvinceName,
    ch.ChannelCode,
    COUNT(DISTINCT f.OrderNumber) AS Pedidos,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
LEFT  JOIN dbo.Customer c  ON c.CustomerKey = f.CustomerKey
LEFT  JOIN dbo.Province pr ON pr.ProvinceKey = c.ProvinceKey
GROUP BY pr.Region, pr.ProvinceName, ch.ChannelCode
ORDER BY pr.Region, pr.ProvinceName, ch.ChannelCode;
GO


/* =========================================================
   17) VIEW: KPIs por Canal + Categoría 
========================================================= */
IF OBJECT_ID('dbo.VW_KPIs_ChannelCategory', 'V') IS NOT NULL
    DROP VIEW dbo.VW_KPIs_ChannelCategory;
GO

CREATE VIEW dbo.VW_KPIs_ChannelCategory
AS
SELECT
    ch.ChannelCode,
    p.Category,
    COUNT(DISTINCT f.OrderNumber) AS Pedidos,
    SUM(f.Quantity) AS Unidades,
    SUM(f.NetSalesAmount) AS Ventas_Netas,
    SUM(f.CommissionAmount) AS Comisiones,
    SUM(f.RefundAmount) AS Devoluciones,
    SUM(f.RealMarginAmount) AS Margen_Real,
    CAST(
        CASE WHEN SUM(f.NetSalesAmount)=0 THEN 0
             ELSE (SUM(f.RealMarginAmount)/SUM(f.NetSalesAmount))*100
        END
    AS DECIMAL(10,2)) AS Margen_Real_Pct
FROM dbo.OrderLines f
INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
INNER JOIN dbo.Product p  ON p.ProductKey  = f.ProductKey
GROUP BY ch.ChannelCode, p.Category;
GO

-- VIEW
SELECT *
FROM dbo.VW_KPIs_ChannelCategory
ORDER BY ChannelCode, Margen_Real DESC;
GO


/* =========================================================
   18) FUNCIÓN: Top productos por canal en rango de fechas
========================================================= */
IF OBJECT_ID('dbo.fn_TopProductsByChannel', 'IF') IS NOT NULL
    DROP FUNCTION dbo.fn_TopProductsByChannel;
GO

CREATE FUNCTION dbo.fn_TopProductsByChannel
(
    @StartDate DATE,
    @EndDate   DATE,
    @TopN      INT
)
RETURNS TABLE
AS
RETURN
(
    WITH Agg AS
    (
        SELECT
            ch.ChannelCode,
            p.SKU,
            p.ProductName,
            p.Category,
            SUM(f.NetSalesAmount) AS Ventas_Netas,
            SUM(f.RealMarginAmount) AS Margen_Real
        FROM dbo.OrderLines f
        INNER JOIN dbo.DIM_Date d     ON d.DateKey = f.DateKey
        INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
        INNER JOIN dbo.Product p  ON p.ProductKey = f.ProductKey
        WHERE d.DateValue >= @StartDate
          AND d.DateValue <= @EndDate
        GROUP BY ch.ChannelCode, p.SKU, p.ProductName, p.Category
    ),
    Ranked AS
    (
        SELECT
            *,
            CAST(CASE WHEN Ventas_Netas=0 THEN 0 ELSE (Margen_Real/Ventas_Netas)*100 END AS DECIMAL(10,2)) AS Margen_Real_Pct,
            DENSE_RANK() OVER (
                PARTITION BY ChannelCode
                ORDER BY (CASE WHEN Ventas_Netas=0 THEN -9999 ELSE (Margen_Real/Ventas_Netas) END) DESC
            ) AS RankInChannel
        FROM Agg
    )
    SELECT
        ChannelCode,
        RankInChannel,
        SKU,
        ProductName,
        Category,
        Ventas_Netas,
        Margen_Real,
        Margen_Real_Pct
    FROM Ranked
    WHERE RankInChannel <= @TopN
);
GO

-- Ejemplo de uso de la FUNCIÓN
SELECT *
FROM dbo.fn_TopProductsByChannel('2025-03-01','2025-06-30', 5)
ORDER BY ChannelCode, RankInChannel;
GO


/* =========================================================
   19) RESULTADO FINAL 
   Canal + Categoría + Producto (Top por margen en cada canal)
   Insight (qué mide):
   - Tabla final de decisión: top productos por canal y categoría con etiqueta acción.
   Insight (qué buscar):
   - “STOP” para retirar/limitar; “REVISAR” para ajustar precio/costes; “OK” para potenciar.
   Decisión:
   - Define el catálogo óptimo por canal (mix) basado en margen real.
========================================================= */
;WITH Base AS
(
    SELECT
        ch.ChannelCode,
        p.Category,
        p.SKU,
        p.ProductName,
        SUM(f.NetSalesAmount) AS Ventas_Netas,
        SUM(f.RealMarginAmount) AS Margen_Real,
        SUM(f.CommissionAmount) AS Comisiones,
        SUM(f.RefundAmount) AS Devoluciones
    FROM dbo.OrderLines f
    INNER JOIN dbo.Channel ch ON ch.ChannelKey = f.ChannelKey
    INNER JOIN dbo.Product p  ON p.ProductKey  = f.ProductKey
    GROUP BY ch.ChannelCode, p.Category, p.SKU, p.ProductName
),
Scored AS
(
    SELECT
        *,
        CAST(CASE WHEN Ventas_Netas=0 THEN 0 ELSE (Margen_Real/Ventas_Netas)*100 END AS DECIMAL(10,2)) AS Margen_Real_Pct,
        DENSE_RANK() OVER (
            PARTITION BY ChannelCode, Category
            ORDER BY (CASE WHEN Ventas_Netas=0 THEN -9999 ELSE (Margen_Real/Ventas_Netas) END) DESC
        ) AS RankInChannelCategory
    FROM Base
)
SELECT
    ChannelCode,
    Category,
    RankInChannelCategory,
    SKU,
    ProductName,
    Ventas_Netas,
    Margen_Real,
    Margen_Real_Pct,
    Comisiones,
    Devoluciones,
    CASE
        WHEN Margen_Real_Pct < 0 THEN 'STOP: margen negativo'
        WHEN Margen_Real_Pct < 10 THEN 'REVISAR: margen bajo'
        ELSE 'OK: rentable'
    END AS Decision
FROM Scored
WHERE RankInChannelCategory <= 3
ORDER BY ChannelCode, Category, RankInChannelCategory;
GO
