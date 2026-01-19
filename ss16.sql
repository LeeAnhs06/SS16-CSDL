drop database if exists quanlybanhang;
create database quanlybanhang;
use quanlybanhang;

create table customers (
    customer_id int auto_increment primary key,
    customer_name varchar(100) not null,
    phone varchar(20) not null unique,
    address varchar(255)
);
create table products (
    product_id int auto_increment primary key,
    product_name varchar(100) not null unique,
    price decimal(10,2) not null,
    quantity int not null check (quantity >= 0),
    category varchar(50) not null
);
create table employees (
    employee_id int auto_increment primary key,
    employee_name varchar(100) not null,
    birthday date,
    position varchar(50) not null,
    salary decimal(10,2) not null,
    revenue decimal(10,2) default 0
);
create table orders (
    order_id int auto_increment primary key,
    customer_id int,
    employee_id int,
    order_date datetime default current_timestamp,
    total_amount decimal(10,2) default 0,
    foreign key (customer_id) references customers(customer_id),
    foreign key (employee_id) references employees(employee_id)
);
create table orderdetails (
    order_detail_id int auto_increment primary key,
    order_id int,
    product_id int,
    quantity int not null check (quantity > 0),
    unit_price decimal(10,2) not null,
    foreign key (order_id) references orders(order_id),
    foreign key (product_id) references products(product_id)
);

alter table customers
add email varchar(100) not null unique;

alter table employees
drop column birthday;

insert into customers (customer_name, phone, email, address) values
('nguyen an', '0901111111', 'an@gmail.com', 'ha noi'),
('tran binh', '0902222222', 'binh@gmail.com', 'tp hcm'),
('le chi', '0903333333', 'chi@gmail.com', 'da nang'),
('pham dung', '0904444444', 'dung@gmail.com', 'hai phong'),
('hoang em', '0905555555', 'em@gmail.com', 'quang ninh');
insert into products (product_name, price, quantity, category) values
('laptop hp', 1000, 200, 'laptop'),
('chuot logitech', 20, 500, 'phu kien'),
('ban phim co', 50, 300, 'phu kien'),
('man hinh dell', 300, 150, 'monitor'),
('tai nghe sony', 80, 400, 'audio');
insert into employees (employee_name, position, salary) values
('nguyen nam', 'sales', 800),
('tran lan', 'sales', 900),
('pham hung', 'manager', 1500),
('le mai', 'sales', 850),
('hoang tuan', 'sales', 870);
insert into orders (customer_id, employee_id) values
(1,1),
(2,2),
(3,3),
(1,2),
(4,1);

select customer_id, customer_name, email, phone, address
from customers;
update products
set product_name = 'laptop dell xps',
price = 99.99
where product_id = 1;
select o.order_id,c.customer_name,e.employee_name,o.total_amount,o.order_date
from orders o
join customers c on o.customer_id = c.customer_id
join employees e on o.employee_id = e.employee_id;

select c.customer_id,c.customer_name,count(o.order_id) as total_orders
from customers c
left join orders o on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name;

select e.employee_id,e.employee_name,sum(o.total_amount) as revenue
from employees e
join orders o on e.employee_id = o.employee_id
where year(o.order_date) = year(current_date)
group by e.employee_id, e.employee_name;

select p.product_id,p.product_name,sum(od.quantity) as total_quantity
from orderdetails od
join products p on od.product_id = p.product_id
join orders o on od.order_id = o.order_id
where month(o.order_date) = month(current_date)
group by p.product_id, p.product_name
having total_quantity > 100
order by total_quantity desc;

select c.customer_id, c.customer_name
from customers c
left join orders o on c.customer_id = o.customer_id
where o.order_id is null;

select *
from products
where price > (select avg(price) from products);

select c.customer_id,c.customer_name,sum(o.total_amount) as total_spent
from customers c
join orders o on c.customer_id = o.customer_id
group by c.customer_id, c.customer_name
having total_spent = (
    select max(total)
    from (
        select sum(total_amount) as total
        from orders
        group by customer_id
    ) t
);

create view view_order_list as
select o.order_id,c.customer_name,e.employee_name,o.total_amount,o.order_date
from orders o
join customers c on o.customer_id = c.customer_id
join employees e on o.employee_id = e.employee_id
order by o.order_date desc;

create view view_order_detail_product as
select od.order_detail_id,p.product_name,od.quantity,od.unit_price
from orderdetails od
join products p on od.product_id = p.product_id
order by od.quantity desc;

delimiter //

create procedure proc_insert_employee(
    in p_name varchar(100),
    in p_position varchar(50),
    in p_salary decimal(10,2),
    out new_id int
)
begin
insert into employees(employee_name, position, salary)
values (p_name, p_position, p_salary);
set new_id = last_insert_id();
end //

create procedure proc_get_orderdetails(in p_order_id int)
begin
select * from orderdetails
where order_id = p_order_id;
end //

create procedure proc_cal_total_amount_by_order(in p_order_id int)
begin
select count(distinct product_id) as total_products
from orderdetails
where order_id = p_order_id;
end //

delimiter ;

delimiter //

create trigger trigger_after_insert_order_details
before insert on orderdetails
for each row
begin
declare stock int;
select quantity into stock
from products
where product_id = new.product_id;
if stock < new.quantity then
signal sqlstate '45000'
set message_text = 'so luong san pham trong kho khong du';
else
update products
set quantity = quantity - new.quantity
where product_id = new.product_id;
end if;
end //

delimiter ;

delimiter //

create procedure proc_insert_order_details(
    in p_order_id int,
    in p_product_id int,
    in p_quantity int,
    in p_price decimal(10,2)
)
begin
declare order_exists int;
start transaction;
select count(*) into order_exists
from orders
where order_id = p_order_id;
if order_exists = 0 then
signal sqlstate '45000'
set message_text = 'khong ton tai ma hoa don';
end if;
insert into orderdetails(order_id, product_id, quantity, unit_price)
values (p_order_id, p_product_id, p_quantity, p_price);
update orders
set total_amount = total_amount + (p_quantity * p_price)
where order_id = p_order_id;
commit;
end //

delimiter ;
