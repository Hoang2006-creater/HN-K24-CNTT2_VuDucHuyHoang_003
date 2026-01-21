-- tạo database
create database final_test;
use final_test;

-- tables
create table guests(
    guest_id int primary key,
    full_name varchar(50) not null,
    email varchar(50) unique not null,
    phone varchar(50) not null,
    points int check(points >=0) default 0
);

create table guest_profiles(
    profile_id int primary key, 
    guest_id int not null,
    address varchar(100),
    birthday date not null,
    national_id int unique,
    foreign key(guest_id) references guests(guest_id)
);

create table rooms(
    room_id int primary key,
    room_name varchar(50) not null,
    room_type enum('standard','deluxe','suite'),
    price_per_night int check(price_per_night>=0) not null,
    room_status enum('available','occupied','maintenance')
);

create table bookings (
    booking_id int primary key,
    guest_id int not null,
    room_id int not null,
    check_in_date datetime,
    check_out_date datetime,
    total_charge decimal(10,2) not null,
    booking_status enum('pending','completed','cancelled'),
    foreign key (guest_id) references guests(guest_id),
    foreign key (room_id) references rooms(room_id)
);

create table room_log(
    log_id int primary key, 
    room_id int not null,
    action_type enum('check-in','check-out','maintenance','cancelled'),
    change_note varchar(100) not null,
    logged_at datetime,
    foreign key (room_id) references rooms(room_id)
);


-- insert dữ liệu vào trong bảng 

insert into guests values
(1,'nguyen van a','anv@gmail.com','901234567',150),
(2,'tran thi b','btt@gmail.com','912345678',500),
(3,'le van c','cle@yahoo.com','922334455',0),
(4,'pham minh d','dpham@hotmail.com','933445566',1000),
(5,'hoang anh e','ehoang@gmail.com','944556677',20);

insert into guest_profiles values 
(101,1,'123 le loi, q1, hcm','1990-05-15',12345),
(102,2,'456 nguyen hue, q1, hcm','1985-10-20',23456),
(103,3,'789 phan chu trinh, da nang','1995-01-12',34567),
(104,4,'101 hoang hoa tham, ha noi','1988-03-25',45678),
(105,5,'202 tran hung dao, can tho','2000-10-07',56789);

insert into rooms values
(1,'room 101','standard',10,'available'),
(2,'room 202','deluxe',5,'occupied'),
(3,'room 303','suite',50,'available'),
(4,'room 104','standard',0,'occupied'),
(5,'room 205','deluxe',20,'maintenance');

insert into bookings values 
(1001,1,1,'2023-11-15 10:30','2023-11-18 12:00',35500000,'completed'),
(1002,2,2,'2023-12-01 14:20','2023-12-04 12:00',28000000,'completed'),
(1003,1,3,'2024-10-01 09:15','2024-11-01 12:00',500000,'pending'),
(1004,3,4,'2023-05-20 16:45','2023-05-22 12:00',7000000,'cancelled'),
(1005,4,5,'2024-01-18 11:00','2024-01-20 12:00',1200000,'completed');

insert into room_log values 
(1,1,'check-in','guest checked in','2023-01-10 08:00'),
(2,1,'check-out','guest checked out','2023-11-15 10:35'),
(3,4,'maintenance','room reported as damaged','2023-11-20 15:00'),
(4,2,'check-in','new guest arrival','2023-11-25 09:00'),
(5,3,'maintenance','schedule maintenance','2023-01-12 13:00');

-- Phần 1: update 

update guests 
set points = points + 200
where email like '%@gmail.com';


-- delete 
delete from room_log 
where logged_at < '2023-11-10';

-- Phần 2:
-- truy vấn dữ liệu cơ bản 

-- câu 1:
select room_name, price_per_night, room_status 
from rooms 
where price_per_night > 10 
   or room_status = 'maintenance' 
   or room_type = 'suite';

-- câu 2 :
select full_name, email, points
from guests 
where email like '%@gmail.com%';

-- câu 3:
select * 
from bookings 
order by total_charge desc 
limit 3 offset 1;

-- phần 3: truy vấn nâng cao 

-- câu 1:
select g.full_name, gp.national_id, b.booking_id, b.check_in_date, b.total_charge
from guests g
join guest_profiles gp on g.guest_id = gp.guest_id
join bookings b on b.guest_id = g.guest_id;

-- câu 2:
select g.guest_id, g.full_name, sum(b.total_charge) as total_spent
from guests g
join bookings b on g.guest_id = b.guest_id
group by g.guest_id, g.full_name
having total_spent > 20000000;

-- câu 3:
select room_id, room_name, price_per_night
from rooms;

-- phần 4 index và view
-- câu 1:
create index idx_booking_status_date 
on bookings(booking_status, check_in_date);

-- câu 2:
create view vw_guest_booking_stats as
select g.full_name,
       count(b.booking_id) as total_bookings,
       sum(b.total_charge) as total_spent
from bookings b
left join guests g on g.guest_id = b.guest_id
where b.booking_status <> 'cancelled'
group by g.full_name;

select * from vw_guest_booking_stats;
-- phần 5: trigger

delimiter $$

-- câu 1:
create trigger trg_after_update_booking_status 
after update on bookings 
for each row
begin
    if new.booking_status = 'completed' and old.booking_status <> 'completed' then
        insert into room_log(room_id, action_type, change_note, logged_at)
        values (new.room_id, 'check-out', 'booking completed', now());
    end if;
end$$

-- câu 2:
create trigger trg_update_loyalty_points
after insert on bookings
for each row
begin
    if new.booking_status = 'completed' then
        update guests
        set points = points + floor(new.total_charge / 100000)*2
        where guest_id = new.guest_id;
    end if;
end$$

delimiter ;


-- phần 6: stored procedure
delimiter $$

-- câu 1:
create procedure sp_get_room_status (in p_room_id int)
begin
    declare v_room_status varchar(50);

    select room_status into v_room_status 
    from rooms 
    where room_id = p_room_id;

    if v_room_status is null then
        signal sqlstate '45000'
        set message_text='khong ton tai phong';
    elseif v_room_status = 'available' then 
        signal sqlstate '45000'
        set message_text='phong trong';
    elseif v_room_status = 'occupied' then 
        signal sqlstate '45000'
        set message_text='dang co khach';
    elseif v_room_status = 'maintenance' then 
        signal sqlstate '45000'
        set message_text='bao tri';
    end if;
end$$

delimiter ;
