UPDATE author
SET full_name = 'Walter', rating = 5
WHERE author_id = 1
RETURNING author_id

DELETE FROM author
WHERE rating = 5
RETURNING *
