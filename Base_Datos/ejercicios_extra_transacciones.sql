
SET search_path TO modulo2_pgsql;

/*Tables*/

CREATE TABLE users (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE
);

CREATE TABLE products (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    price NUMERIC(10,2) NOT NULL,
    stock INTEGER NOT NULL
);

CREATE TABLE bills (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id INTEGER NOT NULL,
    date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) NOT NULL,

    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE product_per_bill (
    bill_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price NUMERIC(10,2) NOT NULL,

    PRIMARY KEY (bill_id, product_id),

    FOREIGN KEY (bill_id) REFERENCES bills(id),
    FOREIGN KEY (product_id) REFERENCES products(id)
);


/*INSERTS*/

INSERT INTO users (username, email)
VALUES
    ('john_doe', 'john@email.com'),
    ('jane_smith', 'jane@email.com'),
    ('michael_scott', 'michael@email.com'),
    ('sarah_connor', 'sarah@email.com'),
    ('peter_parker', 'peter@email.com');

INSERT INTO products (product_name, price, stock)
VALUES
    ('Laptop', 850.00, 10),
    ('Mouse', 25.50, 30),
    ('Keyboard', 45.00, 20),
    ('Monitor', 220.00, 8),
    ('Headphones', 65.00, 15),
    ('USB Cable', 8.50, 50),
    ('Webcam', 75.00, 12),
    ('Microphone', 110.00, 5);


/*UPDATES*/

ALTER TABLE products
ADD CONSTRAINT check_stock
CHECK (stock >= 0);

ALTER TABLE products
ADD CONSTRAINT check_price
CHECK (price >= 0);

ALTER TABLE product_per_bill
ADD CONSTRAINT check_quantity
CHECK (quantity > 0);

ALTER TABLE product_per_bill
ADD CONSTRAINT check_unit_price
CHECK (unit_price >= 0);

ALTER TABLE bills
ADD CONSTRAINT check_status
CHECK (status IN ('Completed', 'Returned'));


/* EJERCICIOS EXTRA */


SET search_path TO modulo2_pgsql;

ALTER TABLE product_per_bill
ADD delivered BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE bills
DROP CONSTRAINT check_status;

ALTER TABLE bills
ADD CONSTRAINT check_status
CHECK (status IN ('Completed', 'Returned','Pending','Cancelled'));


/* COMPRA MASIVA CON CONTROL POR USUARIO */


DO $$
DECLARE
 
   v_user_id INTEGER:=2;
   v_username VARCHAR(50);
   v_bill_id INTEGER;
   v_item RECORD;
   v_product RECORD;
   v_subtotal NUMERIC(12,2):=0;
   v_total_amount NUMERIC(12,2):=0;

BEGIN

	SELECT username INTO v_username 
	FROM users 
	WHERE id = v_user_id;

	IF NOT FOUND THEN 
		 RAISE EXCEPTION 'El usuario no existe';

	END IF;



    FOR v_item IN

		/*Carrito de compras*/
		/*Genera un conjunto de filas y columnas sin necesidad de crear una tabla física en nuestra base de datos.*/

        SELECT *
        FROM (
            VALUES
                (1, 2,True),
                (3, 4,False),
                (8, 3,False)
        ) AS purchase(product_id, quantity,delivered)
		ORDER BY product_id

    LOOP

        RAISE NOTICE 'Producto: %, Cantidad: %',
            v_item.product_id,
            v_item.quantity;

		IF v_item.quantity IS NULL OR v_item.quantity <=0 THEN

			RAISE EXCEPTION 'Cantidad invalida para el producto ID: %. Cantidad: %',v_item.product_id,v_item.quantity;

		END IF;

		SELECT * INTO v_product 
		FROM products 
		WHERE id = v_item.product_id
		FOR UPDATE;

		IF NOT FOUND THEN

			RAISE EXCEPTION 'El producto no existe';

		END IF;

		IF v_product.stock < v_item.quantity THEN

		    RAISE EXCEPTION 'Stock insuficiente para: %. Disponible: %, Solicitado: %',
		        v_product.product_name,
		        v_product.stock,
		        v_item.quantity;

		END IF;

    END LOOP;


	INSERT INTO bills (user_id,status)
	VALUES (v_user_id,'Pending') 
	RETURNING id INTO v_bill_id;



	FOR v_item IN

		SELECT *
		FROM (
			VALUES
				(1, 2,True),
				(3, 4,False),
				(8, 3,False)
		) AS purchase(product_id, quantity,delivered)
		ORDER BY product_id

	LOOP

		SELECT * INTO v_product
		FROM products
		WHERE id = v_item.product_id;


		UPDATE products
		SET stock= stock-v_item.quantity
		WHERE id = v_product.id;


		INSERT INTO product_per_bill (bill_id,product_id,quantity,unit_price,delivered)
		VALUES (v_bill_id,v_product.id,v_item.quantity,v_product.price,v_item.delivered);


		v_subtotal:= v_product.price*v_item.quantity;

		v_total_amount:=v_total_amount +v_subtotal;


	END LOOP;


	RAISE NOTICE 'Numero de factura:%, Nombre del comprador: %, Monto total: %',v_bill_id,v_username,v_total_amount;

	RAISE NOTICE 'Compra procesada correctamente';

END;
$$;


/* CANCELACION DE FACTURA INCOMPLETA */


DO $$

DECLARE

	v_bill_id INTEGER:=1;
	v_bill_info RECORD;
	v_item RECORD;
   	v_product RECORD;
	   
BEGIN

	SELECT * INTO v_bill_info FROM bills
	WHERE id =v_bill_id FOR UPDATE;

	IF NOT FOUND THEN 
		RAISE EXCEPTION 'La factura no existe';

	END IF;

	IF v_bill_info.status != 'Pending' THEN

		RAISE EXCEPTION 'No se puede cancelar una factura: %',v_bill_info.status;

	END IF;

	FOR v_item IN

		SELECT * FROM product_per_bill
		WHERE bill_id = v_bill_id AND 
		delivered IS FALSE ORDER BY product_id
		FOR UPDATE
		

	LOOP

		RAISE NOTICE 'Producto: %, Cantidad: %',
            v_item.product_id,
            v_item.quantity;

		IF v_item.quantity IS NULL OR v_item.quantity <=0 THEN

			RAISE EXCEPTION 'Cantidad invalida para el producto ID: %. Cantidad: %',v_item.product_id,v_item.quantity;

		END IF;

		SELECT * INTO v_product 
		FROM products
		WHERE id= v_item.product_id FOR UPDATE;

		IF NOT FOUND THEN

			RAISE EXCEPTION 'No existe el producto';
			
		END IF;


		UPDATE products
		SET stock=stock + v_item.quantity
		WHERE id =v_item.product_id;
		
	END LOOP;

		IF NOT FOUND THEN 

			RAISE EXCEPTION 'No se encontro factura con los detalles especificados';
			
		END IF;
		
		UPDATE bills 
		SET status = 'Cancelled'
		WHERE id = v_bill_id;

		RAISE NOTICE 'Estado de la factura actualizado';

END; $$;


/* TRANSACCION CON BLOQUEO OPTIMISTA */


DO $$

DECLARE

	v_user_id INTEGER:=2;
	v_bill_id INTEGER;
	v_product_id INTEGER:=8;
	v_quantity INTEGER:=1;
	v_original_stock INTEGER;
	v_unit_price NUMERIC(10,2);

BEGIN

	PERFORM 1 FROM users
	WHERE id = v_user_id;
	
	IF NOT FOUND THEN
	    RAISE EXCEPTION 'No se encontro usuario con el id: %', v_user_id;
	END IF;

	IF v_quantity IS NULL or v_quantity <= 0 THEN
		RAISE EXCEPTION 'Cantidad solicitada invalida: %', v_quantity;
	END IF;

	SELECT stock, price INTO v_original_stock, v_unit_price
	FROM products 
	WHERE id = v_product_id;

	IF NOT FOUND THEN
		RAISE EXCEPTION 'Producto solicitado no encontrado';
	END IF;
		
	IF v_original_stock < v_quantity THEN
		RAISE EXCEPTION 'Stock insuficiente';
	END IF;


	UPDATE products
	SET stock = stock - v_quantity
	WHERE id = v_product_id AND stock = v_original_stock;

	IF NOT FOUND THEN
		RAISE EXCEPTION 'Stock pudo haber sido modificado por otro usuario.';
	END IF;

	INSERT INTO bills (user_id,status)
	VALUES (v_user_id,'Completed') RETURNING id INTO v_bill_id ;

	INSERT INTO product_per_bill (bill_id,product_id,quantity,unit_price,delivered)
	VALUES (v_bill_id,v_product_id,v_quantity,v_unit_price,True);

	RAISE NOTICE 'Gracias por su compra!';

	
END;
$$;
