create database session13;
use session13;

-- BÀI 1:
-- Tạo bảng người dùng
create table users (
    user_id int auto_increment primary key,       
    username varchar(50) not null unique,          
    email varchar(100) not null unique,         
    created_at date,                          
    post_count int default 0                      
);

-- Tạo bảng bài viết
create table posts (
    post_id int auto_increment primary key,      
    user_id int,                                  
    content text,                               
    created_at datetime,                      
    constraint fk_posts_users
    foreign key (user_id) references users(user_id) on delete cascade
);

-- Thêm dữ liệu mẫu cho users
insert into users (username, email, created_at) values
('an', 'an@example.com', '2025-01-01'),
('binh', 'binh@example.com', '2025-01-02'),
('chi', 'chi@example.com', '2025-01-03');

-- Thêm dữ liệu mẫu cho posts
insert into posts (user_id, content, created_at) values
(1, 'Xin chào, tôi là An!', '2025-01-10 10:00:00'),
(1, 'Bài viết thứ hai của An', '2025-01-10 12:00:00'),
(2, 'Bài viết đầu tiên của Bình', '2025-01-11 09:00:00'),
(3, 'Chi chia sẻ vài suy nghĩ', '2025-01-12 15:00:00');

-- Trigger: Khi thêm bài đăng mới, tăng post_count của người dùng tương ứng lên 1.
delimiter //
create trigger trg_after_insert_post
after insert on posts
for each row
begin
    update users
    set post_count = post_count + 1
    where user_id = new.user_id;
end //
delimiter ;

-- Trigger: Khi xóa bài đăng, giảm post_count của người dùng tương ứng đi 1.
delimiter //
create trigger trg_after_delete_post
after delete on posts
for each row
begin
    update users
    set post_count = post_count - 1
    where user_id = old.user_id;
end //
delimiter ;

-- Kiểm thử: xóa bài viết id=2
delete from posts where post_id = 2;

-- BÀI 2: 
-- Thêm cột like_count vào bảng posts
alter table posts
add like_count int default 0;

-- Tạo bảng lượt thích
create table likes (
    like_id int auto_increment primary key,       
    user_id int,                                 
    post_id int,                                   
    liked_at datetime default current_timestamp,  
    constraint fk_likes_users
    foreign key (user_id) references users(user_id) on delete cascade,
    constraint fk_likes_posts
    foreign key (post_id) references posts(post_id) on delete cascade
);

-- Thêm dữ liệu mẫu cho likes
insert into likes (user_id, post_id, liked_at) values
(2, 1, '2025-01-10 11:00:00'),  
(3, 1, '2025-01-10 13:00:00'),  
(1, 3, '2025-01-11 10:00:00'),  
(3, 4, '2025-01-12 16:00:00');   

-- Trigger: sau khi thêm like thì tăng like_count
delimiter //
create trigger trg_after_insert_like
after insert on likes
for each row
begin
    update posts
    set like_count = like_count + 1
    where post_id = new.post_id;
end //
delimiter ;

-- Trigger: sau khi xóa like thì giảm like_count
delimiter //
create trigger trg_after_delete_like
after delete on likes
for each row
begin
    update posts
    set like_count = like_count - 1
    where post_id = old.post_id;
end //
delimiter ;

-- Tạo view thống kê người dùng
create view user_statistics as
select
    u.user_id,
    u.username,
    u.post_count,
    ifnull(sum(p.like_count), 0) as tong_luot_thich
from users u
left join posts p on u.user_id = p.user_id
group by u.user_id, u.username, u.post_count;

-- Kiểm thử
insert into likes (user_id, post_id, liked_at) values (2, 4, now());
select * from posts where post_id = 4;
select * from user_statistics;
delete from likes where user_id = 2 and post_id = 4;
select * from posts where post_id = 4;
select * from user_statistics;

-- BÀI 3: Mở rộng trigger cho bảng likes
delimiter //
create trigger trg_before_insert_like
before insert on likes
for each row
begin
    declare post_owner int;
    select user_id into post_owner
    from posts
    where post_id = new.post_id;

    if new.user_id = post_owner then
        signal sqlstate '45000'
        set message_text = 'Người dùng không được tự thích bài viết của mình';
    end if;
end //
delimiter ;

delimiter //
create trigger trg_after_insert_like_v2
after insert on likes
for each row
begin
    update posts
    set like_count = like_count + 1
    where post_id = new.post_id;
end //
delimiter ;

delimiter //
create trigger trg_after_delete_like_v2
after delete on likes
for each row
begin
    update posts
    set like_count = like_count - 1
    where post_id = old.post_id;
end //
delimiter ;

delimiter //
create trigger trg_after_update_like
after update on likes
for each row
begin
    update posts
    set like_count = like_count - 1
    where post_id = old.post_id;

    update posts
    set like_count = like_count + 1
    where post_id = new.post_id;
end //
delimiter ;

-- Kiểm thử
insert into likes (user_id, post_id) values (1, 1);   
insert into likes (user_id, post_id) values (2, 3);  
update likes set post_id = 4 where like_id = 2;     
delete from likes where like_id = 3;                 
select * from posts;
select * from user_statistics;

-- BÀI 4: Lịch sử chỉnh sửa bài viết
create table post_history (
    history_id int auto_increment primary key,    
    post_id int,                                 
    old_content text,                          
    new_content text,                            
    changed_at datetime,                    
    changed_by_user_id int,                   
    constraint fk_history_post foreign key (post_id) references posts(post_id) on delete cascade
);

delimiter //
create trigger trg_before_update_post
before update on posts
for each row
begin
    if new.content <> old.content then
        insert into post_history (post_id, old_content, new_content, changed_at, changed_by_user_id)
        values (old.post_id, old.content, new.content, now(), old.user_id);
    end if;
end //
delimiter ;

-- Kiểm thử chỉnh sửa
update posts set content = 'Xin chào, tôi là An! (đã chỉnh sửa)' where post_id = 1;
update posts set content = 'Bài viết đầu tiên của Bình (đã cập nhật)' where post_id = 3;
select * from post_history;

-- BÀI 5:
delimiter //
create procedure them_user(
    in p_username varchar(50),
    in p_email varchar(100),
    in p_created_at date
)
begin
    insert into users (username, email, created_at)
    values (p_username, p_email, p_created_at);
end //
delimiter ;

delimiter //
create trigger trg_before_insert_user
before insert on users
for each row
begin
    if new.email not like '%@%.%' then
        signal sqlstate '45000'
        set message_text = 'Email không hợp lệ, phải chứa @ và .';
    end if;
    if new.username not regexp '^[A-Za-z0-9_]+$' then
        signal sqlstate '45000'
        set message_text = 'Tên người dùng không hợp lệ, chỉ cho phép chữ cái, số và dấu gạch dưới';
    end if;
end //
delimiter ;

call them_user('dung_123', 'dung@example.com', '2025-01-14');   
call them_user('hoa_456', 'hoaexample.com', '2025-01-14');   
call them_user('nam@doe', 'nam@example.com', '2025-01-14');   
select * from users;
