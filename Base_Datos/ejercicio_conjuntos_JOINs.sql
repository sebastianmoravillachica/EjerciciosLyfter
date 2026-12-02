CREATE TABLE authors(
id INTEGER PRIMARY KEY AUTOINCREMENT,
name VARCHAR(25) NOT NULL
);


CREATE TABLE books(
id INTEGER PRIMARY KEY AUTOINCREMENT,
book_title VARCHAR(150) NOT NULL,
author_id INTEGER REFERENCES authors(id)
);


CREATE TABLE customers(
id INTEGER PRIMARY KEY AUTOINCREMENT,
name VARCHAR(25) NOT NULL,
email VARCHAR(254) NOT NULL UNIQUE
);

CREATE TABLE rents(
id INTEGER PRIMARY KEY AUTOINCREMENT,
book_id INTEGER REFERENCES books(id),
customer_id INTEGER REFERENCES customers(id),
state VARCHAR(20) NOT NULL
);


INSERT INTO authors (name) VALUES
('Miguel de Cervantes'),
('Dante Alighieri'),
('Takehiko Inoue'),
('Akira Toriyama'),
('Walt Disney');

INSERT INTO books (book_title, author_id) VALUES
('Don Quijote', 1),
('La Divina Comedia', 2),
('Vagabond 1-3', 3),
('Dragon Ball 1', 4),
('The Book of the 5 Rings', NULL);


INSERT INTO customers (name, email) VALUES
('John Doe', 'j.doe@email.com'),
('Jane Doe', 'jane@doe.com'),
('Luke Skywalker', 'darth.son@email.com');

INSERT INTO rents (book_id, customer_id, state) VALUES
(1, 2, 'Returned'),
(2, 2, 'Returned'),
(1, 1, 'On time'),
(3, 1, 'On time'),
(2, 2, 'Overdue');


-- Obtenga todos los libros y sus autores (en caso de tenerlos)

SELECT books.book_title,authors.name FROM books
LEFT JOIN authors ON authors.id = books.author_id;

-- Obtenga todos los libros que no tienen autor

SELECT * FROM books WHERE author_id is NULL;

-- Obtenga todos los autores que no tienen libros

SELECT authors.* FROM authors
LEFT JOIN books ON books.author_id = authors.id
WHERE books.author_id IS NULL;


--Obtenga todos los libros que han sido rentados en algún momento

SELECT DISTINCT books.* FROM books
INNER JOIN rents ON rents.book_id = books.id;

-- Obtenga todos los libros que nunca han sido rentados

SELECT books.* FROM books
LEFT JOIN rents ON rents.book_id = books.id
WHERE rents.book_id IS NULL;

-- Obtenga todos los clientes que nunca han rentado un libro

SELECT customers.*
FROM customers
LEFT JOIN rents ON rents.customer_id = customers.id
WHERE rents.customer_id IS NULL;


-- Obtenga todos los libros que han sido rentados y están en estado “Overdue”


SELECT DISTINCT books.* FROM books
INNER JOIN rents ON rents.book_id = books.id
WHERE rents.state = 'Overdue';