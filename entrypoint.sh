#!/bin/bash
set -e

# .env ফাইল না থাকলে, এটি একটি খালি ফাইল তৈরি করবে
if [ ! -f .env ]; then
    cp .env.example .env
fi

# Application key generate করুন (যদি না থাকে)
php artisan key:generate --force

# Storage এবং Cache ফোল্ডারগুলোর সঠিক মালিকানা নিশ্চিত করুন 
# (যদি volume ব্যবহার করা হয়, তবে এটি দরকার হতে পারে)
chown -R www-data:www-data storage bootstrap/cache

# অবশেষে, মূল CMD কমান্ডটি চালান (php-fpm)
exec "$@"
