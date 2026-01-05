CREATE TABLE stg_ventas_csv (
 fecha          date,
 producto       text,
 tipo_producto  text,
 cantidad       integer,
 precio_unitario numeric(12,3),
 ciudad         text,
 pais           text,
 tipo_venta     text,
 tipo_cliente   text,
 descuento      numeric(6,3),
 costo_envio    numeric(12,3),
 total          numeric(14,3)
);
CREATE TABLE regiones (
 region_id bigserial PRIMARY KEY,
 pais   text NOT NULL,
 ciudad text NOT NULL,
 UNIQUE (pais, ciudad)
);
CREATE TABLE productos (
 producto_id bigserial PRIMARY KEY,
 producto      text NOT NULL,
 tipo_producto text NOT NULL,
 UNIQUE (producto, tipo_producto)
);
CREATE TABLE clientes (
 cliente_id bigserial PRIMARY KEY,
 tipo_cliente text NOT NULL UNIQUE
);
CREATE TABLE ventas (
 venta_id bigserial PRIMARY KEY,
 fecha date NOT NULL,
 producto_id bigint NOT NULL REFERENCES productos(producto_id),
 cliente_id  bigint NOT NULL REFERENCES clientes(cliente_id),
 region_id   bigint NOT NULL REFERENCES regiones(region_id),
 tipo_venta text NOT NULL,
 cantidad integer NOT NULL,
 precio_unitario numeric(12,3) NOT NULL,
 descuento numeric(6,3) NOT NULL DEFAULT 0,
 costo_envio numeric(12,3) NOT NULL DEFAULT 0,
 total numeric(14,3) NOT NULL
);

INSERT INTO regiones (pais, ciudad)
SELECT DISTINCT pais, ciudad
FROM stg_ventas_csv
WHERE pais IS NOT NULL AND ciudad IS NOT NULL
ON CONFLICT (pais, ciudad) DO NOTHING;

INSERT INTO productos (producto, tipo_producto)
SELECT DISTINCT producto, tipo_producto
FROM stg_ventas_csv
WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL
ON CONFLICT (producto, tipo_producto) DO NOTHING;

INSERT INTO clientes (tipo_cliente)
SELECT DISTINCT tipo_cliente
FROM stg_ventas_csv
WHERE tipo_cliente IS NOT NULL
ON CONFLICT (tipo_cliente) DO NOTHING;
UPDATE stg_ventas_csv
SET precio_unitario =
 ROUND(
   (total - COALESCE(costo_envio,0))
   / NULLIF(cantidad * (1 - COALESCE(descuento,0)), 0)
 , 3)
WHERE precio_unitario IS NULL
 AND total IS NOT NULL
 AND cantidad IS NOT NULL
 AND cantidad > 0
 AND (1 - COALESCE(descuento,0)) <> 0;
SELECT COUNT(*) AS siguen_null
FROM stg_ventas_csv
WHERE precio_unitario IS NULL;

INSERT INTO ventas (
 fecha, producto_id, cliente_id, region_id,
 tipo_venta, cantidad, precio_unitario,
 descuento, costo_envio, total
)
SELECT
 s.fecha,
 p.producto_id,
 c.cliente_id,
 r.region_id,
 TRIM(s.tipo_venta),
 s.cantidad,
 s.precio_unitario,
 COALESCE(s.descuento, 0),
 COALESCE(s.costo_envio, 0),
 s.total
FROM stg_ventas_csv s
JOIN productos p
 ON p.producto = TRIM(s.producto)
AND p.tipo_producto = TRIM(s.tipo_producto)
JOIN clientes c
 ON c.tipo_cliente = TRIM(s.tipo_cliente)
JOIN regiones r
 ON r.pais = TRIM(s.pais)
AND r.ciudad = TRIM(s.ciudad)
WHERE s.fecha IS NOT NULL
 AND s.cantidad IS NOT NULL
 AND s.precio_unitario IS NOT NULL
 AND s.total IS NOT NULL;
UPDATE stg_ventas_csv
SET
 tipo_cliente  = INITCAP(TRIM(tipo_cliente)),
 tipo_venta    = INITCAP(TRIM(tipo_venta)),
 producto      = INITCAP(TRIM(producto)),
 tipo_producto = INITCAP(TRIM(tipo_producto)),
 ciudad        = INITCAP(TRIM(ciudad)),
 pais          = INITCAP(TRIM(pais));
UPDATE stg_ventas_csv
SET precio_unitario =
 ROUND(
   (total - COALESCE(costo_envio,0))
   / NULLIF(cantidad * (1 - COALESCE(descuento,0)), 0)
 , 3)
WHERE precio_unitario IS NULL
 AND total IS NOT NULL
 AND cantidad IS NOT NULL
 AND cantidad > 0
 AND (1 - COALESCE(descuento,0)) <> 0;


INSERT INTO clientes (tipo_cliente)
SELECT DISTINCT tipo_cliente
FROM stg_ventas_csv
WHERE tipo_cliente IS NOT NULL;


INSERT INTO productos (producto, tipo_producto)
SELECT DISTINCT producto, tipo_producto
FROM stg_ventas_csv
WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL;

INSERT INTO regiones (pais, ciudad)
SELECT DISTINCT pais, ciudad
FROM stg_ventas_csv
WHERE pais IS NOT NULL AND ciudad IS NOT NULL;

INSERT INTO ventas (
 fecha, producto_id, cliente_id, region_id,
 tipo_venta, cantidad, precio_unitario,
 descuento, costo_envio, total
)
SELECT
 s.fecha,
 p.producto_id,
 c.cliente_id,
 r.region_id,
 s.tipo_venta,
 s.cantidad,
 s.precio_unitario,
 COALESCE(s.descuento, 0),
 COALESCE(s.costo_envio, 0),
 s.total
FROM stg_ventas_csv s
JOIN productos p
 ON p.producto = s.producto AND p.tipo_producto = s.tipo_producto
JOIN clientes c
 ON c.tipo_cliente = s.tipo_cliente
JOIN regiones r
 ON r.pais = s.pais AND r.ciudad = s.ciudad
WHERE s.fecha IS NOT NULL
 AND s.cantidad IS NOT NULL
 AND s.total IS NOT NULL
 AND s.precio_unitario IS NOT NULL;
UPDATE stg_ventas_csv
SET pais = NULL
WHERE TRIM(COALESCE(pais,'')) = '';
UPDATE stg_ventas_csv
SET ciudad = NULL
WHERE TRIM(COALESCE(ciudad,'')) = '';
DROP TABLE IF EXISTS map_ciudad_pais;
CREATE TABLE map_ciudad_pais AS
WITH freq AS (
 SELECT
   ciudad,
   pais,
   COUNT(*) AS n,
   ROW_NUMBER() OVER (PARTITION BY ciudad ORDER BY COUNT(*) DESC) AS rn
 FROM stg_ventas_csv
 WHERE ciudad IS NOT NULL AND pais IS NOT NULL
 GROUP BY ciudad, pais
)
SELECT ciudad, pais
FROM freq
WHERE rn = 1;
UPDATE stg_ventas_csv s
SET pais = m.pais
FROM map_ciudad_pais m
WHERE s.ciudad = m.ciudad
 AND (s.pais IS NULL OR s.pais <> m.pais);
SELECT ciudad, COUNT(DISTINCT pais) AS paises_distintos
FROM stg_ventas_csv
WHERE ciudad IS NOT NULL AND pais IS NOT NULL
GROUP BY ciudad
HAVING COUNT(DISTINCT pais) > 1
ORDER BY paises_distintos DESC, ciudad;
DROP TABLE IF EXISTS map_producto_tipo;
CREATE TABLE map_producto_tipo AS
WITH freq AS (
 SELECT
   producto,
   tipo_producto,
   COUNT(*) AS n,
   ROW_NUMBER() OVER (PARTITION BY producto ORDER BY COUNT(*) DESC) AS rn
 FROM stg_ventas_csv
 WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL
 GROUP BY producto, tipo_producto
)
SELECT producto, tipo_producto
FROM freq
WHERE rn = 1;
UPDATE stg_ventas_csv s
SET tipo_producto = m.tipo_producto
FROM map_producto_tipo m
WHERE s.producto = m.producto
 AND (s.tipo_producto IS NULL OR s.tipo_producto <> m.tipo_producto);
SELECT producto, COUNT(DISTINCT tipo_producto) AS tipos_distintos
FROM stg_ventas_csv
WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL
GROUP BY producto
HAVING COUNT(DISTINCT tipo_producto) > 1
ORDER BY tipos_distintos DESC, producto;
INSERT INTO clientes (tipo_cliente)
SELECT DISTINCT tipo_cliente
FROM stg_ventas_csv
WHERE tipo_cliente IS NOT NULL
ON CONFLICT (tipo_cliente) DO NOTHING;
INSERT INTO productos (producto, tipo_producto)
SELECT DISTINCT producto, tipo_producto
FROM stg_ventas_csv
WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL
ON CONFLICT (producto, tipo_producto) DO NOTHING;
INSERT INTO regiones (pais, ciudad)
SELECT DISTINCT pais, ciudad
FROM stg_ventas_csv
WHERE pais IS NOT NULL AND ciudad IS NOT NULL
ON CONFLICT (pais, ciudad) DO NOTHING;
SELECT COUNT(*) FROM clientes;
SELECT COUNT(*) FROM productos;
SELECT COUNT(*) FROM regiones;
UPDATE stg_ventas_csv
SET pais = NULL
WHERE TRIM(COALESCE(pais,'')) = '';
UPDATE stg_ventas_csv
SET ciudad = NULL
WHERE TRIM(COALESCE(ciudad,'')) = '';
UPDATE stg_ventas_csv s
SET pais = m.pais
FROM map_ciudad_pais m
WHERE s.ciudad = m.ciudad
 AND s.pais IS NULL;
UPDATE stg_ventas_csv
SET pais = 'Desconocido'
WHERE pais IS NULL;
UPDATE stg_ventas_csv
SET ciudad = 'Desconocido'
WHERE ciudad IS NULL;
TRUNCATE TABLE ventas, regiones
RESTART IDENTITY;
COMMIT;
INSERT INTO regiones (pais, ciudad)
SELECT DISTINCT pais, ciudad
FROM stg_ventas_csv
WHERE pais IS NOT NULL AND ciudad IS NOT NULL
ON CONFLICT (pais, ciudad) DO NOTHING;
INSERT INTO ventas (
 fecha,
 producto_id,
 cliente_id,
 region_id,
 tipo_venta,
 cantidad,
 precio_unitario,
 descuento,
 costo_envio,
 total
)
SELECT
 s.fecha,
 p.producto_id,
 c.cliente_id,
 r.region_id,
 s.tipo_venta,
 s.cantidad,
 s.precio_unitario,
 COALESCE(s.descuento, 0),
 COALESCE(s.costo_envio, 0),
 s.total
FROM stg_ventas_csv s
JOIN productos p
 ON p.producto = s.producto
AND p.tipo_producto = s.tipo_producto
JOIN clientes c
 ON c.tipo_cliente = s.tipo_cliente
JOIN regiones r
 ON r.pais = s.pais
AND r.ciudad = s.ciudad
WHERE s.fecha IS NOT NULL
 AND s.cantidad IS NOT NULL
 AND s.precio_unitario IS NOT NULL
 AND s.total IS NOT NULL;
DROP TABLE IF EXISTS map_producto_tipo;
CREATE TABLE map_producto_tipo AS
WITH freq AS (
 SELECT
   producto,
   tipo_producto,
   COUNT(*) AS n,
   ROW_NUMBER() OVER (PARTITION BY producto ORDER BY COUNT(*) DESC) AS rn
 FROM stg_ventas_csv
 WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL
 GROUP BY producto, tipo_producto
)
SELECT producto, tipo_producto
FROM freq
WHERE rn = 1;
UPDATE stg_ventas_csv s
SET tipo_producto = m.tipo_producto
FROM map_producto_tipo m
WHERE s.producto = m.producto
 AND s.tipo_producto IS NOT NULL
 AND s.tipo_producto <> m.tipo_producto;
UPDATE stg_ventas_csv s
SET tipo_producto = m.tipo_producto
FROM map_producto_tipo m
WHERE s.producto = m.producto
 AND s.tipo_producto IS NULL;
SELECT producto, COUNT(DISTINCT tipo_producto) AS tipos
FROM stg_ventas_csv
WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL
GROUP BY producto
HAVING COUNT(DISTINCT tipo_producto) > 1
ORDER BY tipos DESC, producto;
TRUNCATE TABLE ventas, productos
RESTART IDENTITY;
COMMIT;
INSERT INTO productos (producto, tipo_producto)
SELECT DISTINCT producto, tipo_producto
FROM stg_ventas_csv
WHERE producto IS NOT NULL AND tipo_producto IS NOT NULL
ON CONFLICT (producto, tipo_producto) DO NOTHING;
INSERT INTO ventas (
 fecha, producto_id, cliente_id, region_id,
 tipo_venta, cantidad, precio_unitario,
 descuento, costo_envio, total
)
SELECT
 s.fecha,
 p.producto_id,
 c.cliente_id,
 r.region_id,
 s.tipo_venta,
 s.cantidad,
 s.precio_unitario,
 COALESCE(s.descuento, 0),
 COALESCE(s.costo_envio, 0),
 s.total
FROM stg_ventas_csv s
JOIN productos p
 ON p.producto = s.producto
AND p.tipo_producto = s.tipo_producto
JOIN clientes c
 ON c.tipo_cliente = s.tipo_cliente
JOIN regiones r
 ON r.pais = s.pais
AND r.ciudad = s.ciudad
WHERE s.fecha IS NOT NULL
 AND s.cantidad IS NOT NULL
 AND s.precio_unitario IS NOT NULL
 AND s.total IS NOT NULL;

