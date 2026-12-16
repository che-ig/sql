
CREATE TABLE publisher
(
	publisher_id integer PRIMARY KEY, 
	org_name varchar(128) NOT NULL,
	address text NOT NULL
);

CREATE TABLE book
(
	book_id integer PRIMARY KEY,
	title text NOT NULL,
	isbn varchar(32) NOT NULL
);

CREATE TABLE book
(
    book_id integer PRIMARY KEY,
    title text NOT NULL,
    isbn varchar(32) NOT NULL,
    fk_publisher_id integer REFERENCES publisher(publisher_id) NOT NULL
)

CREATE TABLE person
(
	person_id int PRIMARY KEY,
	first_name varchar(64) NOT NULL,
	last_name varchar(64) NOT NULL
);

CREATE TABLE pasport
(
	passport_id int PRIMARY KEY,
	serial_number int NOT NULL,
	fk_passport_person int REFERENCES person(person_id)
);

CREATE TABLE book
(
    book_id int GENERATED ALWAYS AS IDENTITY NOT NULL,
    title text NOT NULL,
    isbn varchar(32) NOT NULL,
    publisher_id int NOT NULL,
    
    CONSTRAINT PK_book_book_id PRIMARY KEY(book_id)
);
----------------
SELECT *
INTO best_authors
FROM author
WHERE rating > 4.5;

SELECT * FROM best_authors;

INSERT INTO best_authors
SELECT *
FROM author
WHERE rating < 4.5;
