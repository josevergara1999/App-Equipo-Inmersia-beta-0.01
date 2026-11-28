-- Tipo de mascota del cliente y público de cada aviso. Solo agrega columnas; no toca datos.
alter table loyalty_members add column if not exists mascota text check (mascota in ('perro','gato','ambos','otro'));
alter table fp_avisos add column if not exists publico text not null default 'todos' check (publico in ('todos','perro','gato','otro'));
