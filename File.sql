create schema ss11_bai6;
create table ss11_bai6.accounts(
                                   account_id serial primary key ,
                                   name varchar(100),
                                   balance numeric(12,2),
                                   status varchar(10) default 'ACTIVE'
);
create table ss11_bai6.transactions(
                                       trans_id serial primary key ,
                                       from_account_id int references ss11_bai6.accounts(account_id) ,
                                       to_account_id int references ss11_bai6.accounts(account_id) ,

                                       amount numeric(12,2),
                                       status varchar(10) default 'PENDING',
                                       created_at timestamp default now()
);
-- Dữ liệu bảng accounts
INSERT INTO ss11_bai6.accounts (name, balance, status) VALUES
                                                           ('Nguyen Van An', 15000000.00, 'ACTIVE'),
                                                           ('Tran Thi Binh', 8500000.00, 'ACTIVE'),
                                                           ('Le Minh Chau', 23000000.00, 'ACTIVE'),
                                                           ('Pham Quoc Dung', 500000.00, 'ACTIVE'),
                                                           ('Hoang Thi Em', 1200000.00, 'LOCKED'),
                                                           ('Vo Thanh Giang', 45000000.00, 'ACTIVE'),
                                                           ('Do Tuan Hung', 300000.00, 'ACTIVE'),
                                                           ('Bui Ngoc Khanh', 7800000.00, 'ACTIVE'),
                                                           ('Dang Thi Lan', 0.00, 'LOCKED'),
                                                           ('Nguyen Duc Minh', 150000000.00, 'ACTIVE');

-- Dữ liệu bảng transactions
INSERT INTO ss11_bai6.transactions
(from_account_id, to_account_id, amount, status, created_at)
VALUES
    (1, 2, 500000.00, 'SUCCESS', '2025-06-01 08:30:00'),
    (2, 3, 1200000.00, 'SUCCESS', '2025-06-02 10:15:00'),
    (3, 4, 250000.00, 'SUCCESS', '2025-06-03 14:20:00'),
    (4, 1, 100000.00, 'FAILED', '2025-06-04 09:45:00'),
    (6, 2, 5000000.00, 'SUCCESS', '2025-06-05 16:10:00'),
    (7, 8, 150000.00, 'PENDING', '2025-06-06 11:25:00'),
    (10, 1, 25000000.00, 'SUCCESS', '2025-06-07 13:40:00'),
    (8, 3, 750000.00, 'FAILED', '2025-06-08 15:00:00'),
    (1, 6, 2000000.00, 'PENDING', '2025-06-09 18:20:00'),
    (2, 10, 10000000.00, 'SUCCESS', '2025-06-10 07:50:00');

create or replace procedure transaction_bank_account(
    id_gui int,
    id_nhan int,
    so_tien numeric
)
language plpgsql
as
    $$
    declare
v_so_du_gui numeric;
        v_so_du_nhan numeric;

        v_status_gui varchar;
        v_status_nhan varchar;
        v_trans_id int;
begin

        if not exists(select 1 from ss11_bai6.accounts where account_id = id_gui) then
            raise exception 'Tài khoản người gửi không tồn tại';
end if;

        --Tránh deadlock khi cả 2 user chuyển cho nhau cùng lúc
        --bằng cách lock theo thứ tự
        if id_gui < id_nhan then
select status , balance
into v_status_gui, v_so_du_gui
from ss11_bai6.accounts
where account_id = id_gui
    for update ;

select status ,balance
into v_status_nhan,v_so_du_nhan
from ss11_bai6.accounts
where account_id = id_nhan
    for update ;
else
select status ,balance
into v_status_nhan,v_so_du_nhan
from ss11_bai6.accounts
where account_id = id_nhan
    for update ;

select status , balance
into v_status_gui, v_so_du_gui
from ss11_bai6.accounts
where account_id = id_gui
    for update ;
end if;

        if v_status_gui != 'ACTIVE' then
            raise exception 'Tài khoản người gửi không còn hoạt động';
end if;

        if not exists(select 1 from ss11_bai6.accounts where account_id = id_nhan) then
            raise exception 'Tài khoản người nhận không tồn tại';
end if;



        if id_gui = id_nhan then
            raise exception 'Không thể tự chuyển cho chính mình!';
end if;

        if v_status_nhan != 'ACTIVE' then
            raise exception 'Tài khoản người nhận không còn hoạt động';
end if;

        if so_tien <= 0 then
            raise exception 'Số tiền gửi không được nhỏ hơn 0!';
end if;


        if so_tien > v_so_du_gui then
            raise exception 'Số dư trong tài khoản không đủ để thực hiện chuyển tiền!';
end if;

INSERT INTO ss11_bai6.transactions
(from_account_id, to_account_id, amount, status)
VALUES
    (id_gui, id_nhan, so_tien, 'PENDING')
    returning trans_id into v_trans_id;

update ss11_bai6.accounts
set balance = balance - so_tien
where account_id = id_gui;

update ss11_bai6.accounts
set balance = balance + so_tien
where account_id = id_nhan;

UPDATE ss11_bai6.transactions
SET status = 'SUCCESS'
WHERE trans_id = v_trans_id;

raise notice 'Chuyển tiền thành công';

exception
    when others then

        if v_trans_id is not null then
UPDATE ss11_bai6.transactions
SET status = 'FAILED'
WHERE trans_id = v_trans_id;
end if;


        raise exception 'ERROR: %',SQLERRM;


end;
    $$;

call transaction_bank_account(6,3,1000000);
call transaction_bank_account(3,6,2000000);
select *
from ss11_bai6.accounts
where account_id = 3;
select *
from ss11_bai6.accounts
where account_id = 6;
select *
from ss11_bai6.transactions;
