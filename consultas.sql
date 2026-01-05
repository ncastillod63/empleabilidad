-- 1-Total de ventas por región
SELECT
  r.pais,
  r.ciudad,
  SUM(v.total) AS total_ventas
FROM ventas v
JOIN regiones r
  ON r.region_id = v.region_id
GROUP BY r.pais, r.ciudad
ORDER BY total_ventas DESC;

-- 2-Obtener el top 5 de productos por monto vendido.

SELECT
  p.producto,
  p.tipo_producto,
  SUM(v.total) AS monto_vendido
FROM ventas v
JOIN productos p
  ON p.producto_id = v.producto_id
GROUP BY p.producto, p.tipo_producto
ORDER BY monto_vendido DESC
LIMIT 5;

-- 3. Ticket promedio por cliente
SELECT
  c.tipo_cliente,
  AVG(v.total) AS ticket_promedio
FROM ventas v
JOIN clientes c
  ON c.cliente_id = v.cliente_id
GROUP BY c.tipo_cliente
ORDER BY ticket_promedio DESC;

-- 4. Identificar clientes sin ventas asociadas
SELECT
  c.cliente_id,
  c.tipo_cliente
FROM clientes c
LEFT JOIN ventas v
  ON v.cliente_id = c.cliente_id
WHERE v.cliente_id IS NULL;

-- 5. Ventas totales por categoría y región
SELECT
  p.tipo_producto AS categoria,
  r.pais,
  r.ciudad,
  SUM(v.total) AS total_ventas
FROM ventas v
JOIN productos p
  ON p.producto_id = v.producto_id
JOIN regiones r
  ON r.region_id = v.region_id
GROUP BY
  p.tipo_producto,
  r.pais,
  r.ciudad
ORDER BY
  p.tipo_producto,
  total_ventas DESC;


-- 6. Ranking de clientes por ventas (RANK)
SELECT
  c.tipo_cliente,
  SUM(v.total) AS total_ventas,
  RANK() OVER (ORDER BY SUM(v.total) DESC) AS ranking_cliente
FROM ventas v
JOIN clientes c
  ON c.cliente_id = v.cliente_id
GROUP BY c.tipo_cliente
ORDER BY ranking_cliente;


-- 7. Comparación de ventas por año (YoY)
WITH ventas_anuales AS (
  SELECT
    EXTRACT(YEAR FROM fecha) AS anio,
    SUM(total) AS total_ventas
  FROM ventas
  GROUP BY anio
)
SELECT
  anio,
  total_ventas,
  LAG(total_ventas) OVER (ORDER BY anio) AS ventas_anio_anterior,
  total_ventas
    - LAG(total_ventas) OVER (ORDER BY anio) AS variacion_absoluta,
  ROUND(
    100.0 * (total_ventas - LAG(total_ventas) OVER (ORDER BY anio))
    / LAG(total_ventas) OVER (ORDER BY anio),
    2
  ) AS variacion_porcentual
FROM ventas_anuales
ORDER BY anio;

-- 8. Porcentaje de participación de cada categoría sobre el total
SELECT
  p.tipo_producto AS categoria,
  SUM(v.total) AS total_ventas_categoria,
  ROUND(
    100.0 * SUM(v.total) / SUM(SUM(v.total)) OVER (),
    2
  ) AS porcentaje_participacion
FROM ventas v
JOIN productos p
  ON p.producto_id = v.producto_id
GROUP BY p.tipo_producto
ORDER BY porcentaje_participacion DESC;