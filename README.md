# ProyectoSql
## 1. Descripción general del proyecto

Este proyecto consiste en el diseño, implementación y análisis exploratorio de una base de datos relacional orientada al análisis del **margen real en un negocio eCommerce**.

El objetivo principal no es solo analizar ventas, sino entender **qué parte del negocio es realmente rentable**, teniendo en cuenta:
- Coste de producto
- Comisiones por canal
- Costes logísticos
- Descuentos
- Devoluciones

Para ello se ha construido un **modelo en estrella** con una tabla de hechos y varias tablas de dimensiones, y se ha realizado un **EDA completo en SQL** enfocado a la toma de decisiones de negocio.

Los datos utilizados son **ficticios**, generados mediante herramientas de IA, debido a la confidencialidad de los datos reales de la empresa.


## 2. Modelo de datos

### 2.1 Enfoque del modelo

El modelo sigue una arquitectura **Star Schema (modelo en estrella)**:

- **Tabla de Hechos**: `OrderLines`
- **Tablas de Dimensiones**:
  - `DIM_Date`
  - `Channel`
  - `Product`
  - `Customer`
  - `Province`

La **granularidad** de la tabla de hechos es:
> **1 fila = 1 línea de pedido (producto dentro de un pedido)**

Esto permite analizar el margen:
- Por pedido
- Por producto
- Por canal
- Por categoría
- Por cliente
- Por ubicación geográfica
- Por fecha


### 2.2 Tabla de hechos: OrderLines

Contiene las métricas económicas reales del negocio.

Principales columnas:
- Identificadores: `OrderNumber`, `LineNumber`
- Claves foráneas: `DateKey`, `ChannelKey`, `ProductKey`, `CustomerKey`
- Métricas de venta: `GrossAmount`, `DiscountAmount`, `NetSalesAmount`
- Costes: `ProductCostAmount`, `ShippingCostAlloc`, `CommissionAmount`, `RefundAmount`
- Métrica clave: `RealMarginAmount`

El **margen real** se calcula teniendo en cuenta todos los costes asociados a cada línea de pedido.


### 2.3 Tablas de dimensiones

- **DIM_Date**  
  Proporciona el contexto temporal (día, mes, año, fin de semana).

- **Channel**  
  Representa el canal de venta (WEB, AMAZON, MIRAVIA, SHEIN).  
  Es clave para analizar el impacto de las comisiones y devoluciones.

- **Product**  
  Contiene información de catálogo: SKU, categoría, marca, coste y precio.

- **Customer**  
  Permite analizar comportamiento de clientes identificados vs ventas anónimas.

- **Province**  
  Añade contexto geográfico para análisis regionales y logísticos.


## 3. Normalización y decisiones de diseño

- Se ha optado por **normalizar las dimensiones** para:
  - Evitar duplicidad de texto
  - Mejorar la integridad referencial
  - Facilitar el mantenimiento

- La tabla de hechos se mantiene **desnormalizada en métricas**, pero normalizada en claves.

- Se utilizan:
  - **Primary Keys** técnicas (`IDENTITY`)
  - **Foreign Keys** para asegurar coherencia
  - **Constraints** (`CHECK`, `NOT NULL`, `UNIQUE`, `DEFAULT`) para calidad de dato

- Se incluyen **columnas calculadas PERSISTED** para el margen real, evitando recalcularlo en cada consulta.


## 4. Carga de datos (02_data.sql)

El script de carga:
- Limpia previamente las tablas para permitir reejecución
- Inserta:
  - Todas las provincias de España
  - Canales de venta
  - 25 productos
  - 50 clientes
  - Calendario completo de 2025
- Genera automáticamente **líneas de pedido realistas**:
  - Número variable de líneas por pedido
  - Cantidades aleatorias
  - Descuentos, comisiones y devoluciones con probabilidades realistas
- Se ejecuta dentro de una **transacción** con control de errores (`TRY / CATCH`)


## 5. Análisis Exploratorio de Datos (03_eda.sql)

El EDA está estructurado en dos grandes ejes:

### 5.1 Eje 1: Canales de venta
- Comparación de ventas netas vs margen real
- Impacto de comisiones y devoluciones
- Identificación de canales con alto volumen pero baja rentabilidad
- Ranking de productos por canal

### 5.2 Eje 2: Producto y categoría
- Rentabilidad por categoría
- Share de margen sobre el total
- Productos top y productos problemáticos
- Cruce canal x categoría para detectar mix óptimo

Además, se incluyen:
- Análisis temporal (diario y mensual)
- Margen acumulado
- Calidad de dato (clientes identificados vs anónimos)
- Análisis geográfico por provincia y canal


## 6. Vista y función

- **Vista**: `VW_KPIs_ChannelCategory`  
  Resume KPIs clave por canal y categoría, ideal para dashboards.

- **Función**: `fn_TopProductsByChannel`  
  Devuelve los productos más rentables por canal en un rango de fechas configurable.


## 7. Resultado final

El proyecto culmina con una **consulta final de decisión** que muestra:

- Canal
- Categoría
- Producto
- Margen real
- Margen %
- Etiqueta de decisión:
  - OK: rentable
  - REVISAR: margen bajo
  - STOP: margen negativo

Esta tabla permite definir un **catálogo óptimo por canal**, basado en rentabilidad real y no solo en volumen de ventas.


## 8. Archivos del proyecto

- `01_schema.sql`  
  Creación del modelo, tablas, constraints, índices.

- `02_data.sql`  
  Carga de datos y generación automática de pedidos.

- `03_eda.sql`  
  Análisis exploratorio completo y consultas de negocio.  

- `model.png`  
  Diagrama entidad-relación del modelo.


## 9. Conclusión

Este proyecto demuestra:
- Diseño correcto de un modelo relacional orientado a análisis
- Uso avanzado de SQL (CTEs, ventanas, vistas, funciones)
- Capacidad de traducir datos en **decisiones de negocio reales**
- Enfoque claro en rentabilidad y no solo en ventas

El resultado es un sistema preparado para análisis, reporting y toma de decisiones estratégicas en un entorno eCommerce.

