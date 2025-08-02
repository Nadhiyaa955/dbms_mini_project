Create Tables
CREATE TABLE Cart (
 Cart_id VARCHAR2(7) PRIMARY KEY
);
CREATE TABLE Customer (
 Customer_id VARCHAR2(6) PRIMARY KEY,
 c_pass VARCHAR2(10) NOT NULL,
 Name VARCHAR2(20) NOT NULL,
 Address VARCHAR2(20) NOT NULL,
 Pincode NUMBER(6) NOT NULL,
 Phone_number NUMBER(10) NOT NULL,
 Cart_id VARCHAR2(7) NOT NULL,
 FOREIGN KEY (Cart_id) REFERENCES Cart(Cart_id)
);
CREATE TABLE Seller (
 Seller_id VARCHAR2(6) PRIMARY KEY,
 s_pass VARCHAR2(10) NOT NULL,
 Name VARCHAR2(20) NOT NULL,
 Address VARCHAR2(10) NOT NULL
);
CREATE TABLE Seller_Phone_num (
 Phone_num NUMBER(10) NOT NULL,
 Seller_id VARCHAR2(6) NOT NULL,
 PRIMARY KEY (Phone_num, Seller_id),
 FOREIGN KEY (Seller_id) REFERENCES Seller(Seller_id) ON DELETE CASCADE
);
CREATE TABLE Payment (
 payment_id VARCHAR2(7) PRIMARY KEY,
 payment_date DATE NOT NULL,
 Payment_type VARCHAR2(10) NOT NULL,
 Customer_id VARCHAR2(6) NOT NULL,
 Cart_id VARCHAR2(7) NOT NULL,
 total_amount NUMBER(6),
 FOREIGN KEY (Customer_id) REFERENCES Customer(Customer_id),
 FOREIGN KEY (Cart_id) REFERENCES Cart(Cart_id)
);
CREATE TABLE Product (
 Product_id VARCHAR2(7) PRIMARY KEY,
 Type VARCHAR2(7) NOT NULL,
 Color VARCHAR2(15) NOT NULL,
 P_Size VARCHAR2(2) NOT NULL,
 Gender CHAR(1) NOT NULL,
 Commission NUMBER(2) NOT NULL,
 Cost NUMBER(5) NOT NULL,
 Quantity NUMBER(2) NOT NULL,
 Seller_id VARCHAR2(6),
 FOREIGN KEY (Seller_id) REFERENCES Seller(Seller_id) ON DELETE SET NULL
);
12
CREATE TABLE Cart_item (
 Quantity_wished NUMBER(1) NOT NULL,
 Date_Added DATE NOT NULL,
 Cart_id VARCHAR2(7) NOT NULL,
 Product_id VARCHAR2(7) NOT NULL,
 purchased VARCHAR2(3) DEFAULT 'NO',
 PRIMARY KEY (Cart_id, Product_id),
 FOREIGN KEY (Cart_id) REFERENCES Cart(Cart_id),
 FOREIGN KEY (Product_id) REFERENCES Product(Product_id)
);
-- Insert Data
INSERT INTO Cart VALUES('crt1011');
INSERT INTO Customer VALUES('cid100','ABCM1235','rajat','G-453',632014,9893135876,'crt1011');
INSERT INTO Seller VALUES('sid100','12345','aman','delhi cmc');
INSERT INTO Product VALUES('pid1001','jeans','red','32','M',10,10005,20,'sid100');
INSERT INTO Seller_Phone_num VALUES(9943336206,'sid100');
INSERT INTO Cart_item VALUES(3,TO_DATE('10-OCT-1999','DD-MON-YYYY'),'crt1011','pid1001','Y');
INSERT INTO Payment VALUES('pmt1001',TO_DATE('10-OCT-1999','DD-MONYYYY'),'online','cid100','crt1011',NULL);
-- Queries
SELECT * FROM Product WHERE Product_id IN (
 SELECT Product_id FROM Cart_item WHERE Cart_id IN (
 SELECT Cart_id FROM Customer WHERE Customer_id='cid100'
 ) AND purchased='NO'
);
SELECT Product_id, Quantity_wished FROM Cart_item
WHERE purchased='Y' AND Cart_id IN (
 SELECT Cart_id FROM Customer WHERE Customer_id='cid101'
);
SELECT Product_id, Color, Cost, Seller_id FROM Product
WHERE Type='jeans' AND P_Size='32' AND Gender='F' AND Quantity>0;
DELETE FROM Cart_item WHERE Product_id='pid1001' AND Cart_id IN (
 SELECT Cart_id FROM Customer WHERE Customer_id='cid100'
);
DELETE FROM Seller WHERE Seller_id = 'sid100';
UPDATE Product SET Quantity = 0 WHERE Seller_id IS NULL;
SELECT COUNT(Product_id) AS count_pid, Date_Added FROM Cart_item
WHERE purchased='Y'
GROUP BY Date_Added;
SELECT SUM(Quantity_wished * Cost) AS total_payable
FROM Product p JOIN Cart_item c ON p.Product_id = c.Product_id
WHERE c.Product_id IN (
 SELECT Product_id FROM Cart_item
WHERE Cart_id IN (
 SELECT Cart_id FROM Customer WHERE Customer_id='cid101'
 ) AND purchased='Y'
);
SELECT * FROM Customer WHERE Customer_id NOT IN (
 SELECT Customer_id FROM Payment
);
SELECT SUM(Quantity_wished * Cost * Commission/100) AS total_profit
FROM Product p JOIN Cart_item c ON p.Product_id = c.Product_id
WHERE purchased='Y';
-- Procedures and Functions
CREATE OR REPLACE PROCEDURE cost_filter(c IN NUMBER, t IN VARCHAR2) IS
 cs Product.Cost%TYPE;
 ty Product.Type%TYPE;
 id Product.Product_id%TYPE;
 CURSOR cf IS
 SELECT Product_id, Cost, Type FROM Product
 WHERE Cost < c AND Type = t;
BEGIN
 OPEN cf;
 LOOP
 FETCH cf INTO id, cs, ty;
 EXIT WHEN cf%NOTFOUND;
 DBMS_OUTPUT.PUT_LINE('Product ' || id || ' has cost ' || cs || ' and the type is ' || ty);
 END LOOP;
 CLOSE cf;
EXCEPTION
 WHEN NO_DATA_FOUND THEN
 DBMS_OUTPUT.PUT_LINE('Sorry no such products exist');
END;
/
CREATE OR REPLACE FUNCTION totalProducts(sId IN VARCHAR2) RETURN NUMBER IS
 total NUMBER(2) := 0;
BEGIN
 SELECT COUNT(*) INTO total
 FROM Product
 WHERE Seller_id = sId;
 RETURN total;
END;
/
DECLARE
 c NUMBER(2);
BEGIN
 c := totalProducts('sid102');
 DBMS_OUTPUT.PUT_LINE('Total products is : ' || c);
END;
/
CREATE OR REPLACE PROCEDURE prod_details(p_id IN VARCHAR2) IS
 quan NUMBER(2);
BEGIN
 SELECT Quantity INTO quan FROM Product WHERE Product_id = p_id;
 DBMS_OUTPUT.PUT_LINE('Quantity available: ' || quan);
EXCEPTION
 WHEN NO_DATA_FOUND THEN
 DBMS_OUTPUT.PUT_LINE('Sorry no such product exist !!');
END;
/
CREATE OR REPLACE FUNCTION numCartId(cd IN VARCHAR2) RETURN NUMBER IS
 total NUMBER(2) := 0;
BEGIN
 SELECT COUNT(*) INTO total
 FROM Cart_item
 WHERE Cart_id = cd;
 RETURN total;
END;
/
CREATE OR REPLACE FUNCTION total_cost(cId IN VARCHAR2) RETURN NUMBER IS
 total NUMBER(6) := 0;
BEGIN
 SELECT SUM(p.Cost)
 INTO total
 FROM Product p JOIN Cart_item c ON p.Product_id = c.Product_id
 WHERE c.Cart_id = cId;
 RETURN total;
END;
/
-- Triggers
CREATE OR REPLACE TRIGGER before_customer
BEFORE INSERT ON Customer
FOR EACH ROW
DECLARE
 c VARCHAR2(7);
 n NUMBER(2);
BEGIN
 c := :NEW.Cart_id;
 n := numCartId(c);
 IF n > 0 THEN
 RAISE_APPLICATION_ERROR(-20001, 'Cart already exists for another customer!');
 ELSE
 INSERT INTO Cart VALUES (c);
 END IF;
END;
/
CREATE OR REPLACE TRIGGER before_pay_up
BEFORE INSERT ON Payment
FOR EACH ROW
DECLARE
 total NUMBER(6);
BEGIN
 total := total_cost(:NEW.Cart_id);
 :NEW.total_amount := total;
END;
