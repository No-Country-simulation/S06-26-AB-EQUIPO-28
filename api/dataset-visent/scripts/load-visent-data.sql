\set ON_ERROR_STOP on
\ir staging.sql

TRUNCATE TABLE
    staging.assinantes,
    staging.antennas,
    staging.tensor_concentracao,
    staging.tensor_od,
    staging.tensor_tempo_deslocamento;

\copy staging.assinantes FROM 'csv/assinantes.csv' WITH (FORMAT csv, HEADER true)
\copy staging.antennas FROM 'csv/antenas_flp.csv' WITH (FORMAT csv, HEADER true)
\copy staging.tensor_concentracao FROM 'csv/tensor_concentracao.csv' WITH (FORMAT csv, HEADER true)
\copy staging.tensor_od FROM 'csv/tensor_od.csv' WITH (FORMAT csv, HEADER true)
\copy staging.tensor_tempo_deslocamento FROM 'csv/tensor_tempo_deslocamento.csv' WITH (FORMAT csv, HEADER true)

\ir etl-process.sql
