-- Creates the log table to show what as happened such as updates errors and the history of the tables
-- NEVER DROP THIS TABLE BECAUSE IT HOLDS HISTORY

create table if not exists silver.load_log (
    log_id       int auto_increment primary key,
    table_name   varchar(50),
    rows_loaded  int,
    started_at   datetime(6),
    finished_at  datetime(6),
    seconds      decimal(10,3),
    status       varchar(20)  default 'success',
    error_message varchar(500)
);

alter table silver.load_log
    add column status        varchar(20)  default 'success',
    add column error_message varchar(500);