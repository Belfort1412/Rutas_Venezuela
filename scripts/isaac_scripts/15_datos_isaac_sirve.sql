-- =====================================================================
-- 15_datos_isaac_sirve.sql: paradas que sirven a cada ruta
-- Autor: Isaac Rodriguez
-- Gestor: MariaDB 10.4
-- =====================================================================
-- Va después de 14_datos_carlos.sql porque necesita sus rutas y los hitos
-- de cada ruta (RR-10).
USE rutasvenezuela;
SET NAMES utf8mb4;
-- [Autor: Isaac Rodriguez]
INSERT INTO sirve VALUES
  ('MET-L1-CAPITOLIO', 'Distrito Capital', 'Libertador', 'Ruta del Casco Histórico de Caracas'),
  ('MET-L1-CAPITOLIO', 'Distrito Capital', 'Libertador', 'Ruta Bolivariana'),
  ('MET-L1-CAPITOLIO', 'Distrito Capital', 'Libertador', 'Mi paseo por el centro'),
  ('MET-L1-LA-HOYADA', 'Distrito Capital', 'Libertador', 'Ruta del Casco Histórico de Caracas'),
  ('MET-L1-LA-HOYADA', 'Distrito Capital', 'Libertador', 'Ruta Bolivariana'),
  ('MET-L1-LA-HOYADA', 'Distrito Capital', 'Libertador', 'Mi paseo por el centro'),
  ('MET-L1-BELLAS-ARTES', 'Distrito Capital', 'Libertador', 'Ruta de los Museos de Los Caobos'),
  ('MCB-PARQUE-CENTRAL', 'Distrito Capital', 'Libertador', 'Ruta de los Museos de Los Caobos'),
  ('BUS-CCS-PANTEON', 'Distrito Capital', 'Libertador', 'Ruta del Casco Histórico de Caracas'),
  ('BUS-CCS-PANTEON', 'Distrito Capital', 'Libertador', 'Ruta Bolivariana'),
  ('BUS-CCS-LA-PASTORA', 'Distrito Capital', 'Libertador', 'Ruta Bolivariana'),
  ('MET-L1-ALTAMIRA', 'Miranda', 'El Hatillo', 'Domingo en El Hatillo y Altamira'),
  ('MET-L1-PETARE', 'Miranda', 'Sucre', 'Ruta del Cacao'),
  ('BUS-HATILLO-PLAZA', 'Miranda', 'El Hatillo', 'Domingo en El Hatillo y Altamira'),
  ('TRO-MER-CENTRO', 'Mérida', 'Libertador', 'Ruta del Cacao'),
  ('TRO-MER-CENTRO', 'Mérida', 'Libertador', 'Circuito Casco Central y Sierra Nevada'),
  ('TRO-MER-CENTRO', 'Mérida', 'Libertador', 'Tarde merideña en familia'),
  ('TEL-MUK-BARINITAS', 'Mérida', 'Libertador', 'Circuito Casco Central y Sierra Nevada'),
  ('TEL-MUK-BARINITAS', 'Mérida', 'Libertador', 'Tarde merideña en familia'),
  ('BUS-RAN-SAN-RAFAEL', 'Mérida', 'Rangel', 'Ruta del Páramo'),
  ('BUS-RAN-MUCUBAJI', 'Mérida', 'Rangel', 'Ruta del Páramo'),
  ('BUS-CORO-CENTRO', 'Falcón', 'Miranda', 'Ruta Colonial de Coro'),
  ('BUS-CORO-MEDANOS', 'Falcón', 'Miranda', 'Ruta Colonial de Coro'),
  ('EMB-CBO-ORINOCO', 'Bolívar', 'Angostura del Orinoco', 'Ruta del Orinoco'),
  ('BUS-CBO-CATEDRAL', 'Bolívar', 'Angostura del Orinoco', 'Ruta del Orinoco'),
  ('BUS-BQTO-SANTA-ROSA', 'Lara', 'Iribarren', 'Ruta de la Fe Larense'),
  ('BUS-BQTO-OBELISCO', 'Lara', 'Iribarren', 'Ruta de la Fe Larense'),
  ('BUS-BQTO-CATEDRAL', 'Lara', 'Iribarren', 'Ruta de la Fe Larense'),
  ('BUS-CUM-CENTRO', 'Sucre', 'Sucre', 'Ruta de la Primogénita'),
  ('BUS-MCBO-BASILICA', 'Zulia', 'Maracaibo', 'Ruta de la Chinita'),
  ('BUS-MCBO-SALADILLO', 'Zulia', 'Maracaibo', 'Ruta de la Chinita'),
  ('BUS-MCY-AERONAUTICO', 'Aragua', 'Girardot', 'Ruta Aérea de Maracay'),
  ('BUS-MCY-ZOOLOGICO', 'Aragua', 'Girardot', 'Ruta Aérea de Maracay');
