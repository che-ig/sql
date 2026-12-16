
ALTER TABLE book
ADD COLUMN fk_publisher_id INTEGER;

ALTER TABLE book
ADD CONSTRAINT fk_book_publisher
FOREIGN KEY (fk_publisher_id) REFERENCES publisher(publisher_id);

ALTER TABLE passport
ADD COLUMN registration text NOT NULL;

-- удаляет значение по умолчанию у столбца status в таблице customer.
ALTER TABLE customer
ALTER COLUMN status DROP DEFAULT
