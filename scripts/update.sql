SELECT * FROM author

UPDATE author
SET full_name = 'Elias', rating = 5
WHERE author_id = 1

----------

DELETE FROM author
WHERE rating < 4.5
---------------
DELETE FROM author;

TRUNCATE TABLE author;
