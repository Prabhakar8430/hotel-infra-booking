-- seed.sql
-- Seeds hotel_bookings with 150 rows spanning multiple cities, orgs, and
-- statuses, with created_at spread both inside and outside the last 30 days
-- so the target query's date filter is actually exercised. Also seeds
-- booking_events for a subset of bookings.

DO $$
DECLARE
    org_ids UUID[] := ARRAY[
        gen_random_uuid(), gen_random_uuid(), gen_random_uuid(),
        gen_random_uuid(), gen_random_uuid()
    ];
    cities TEXT[] := ARRAY['delhi', 'mumbai', 'bengaluru', 'nagpur', 'pune', 'hyderabad'];
    statuses TEXT[] := ARRAY['confirmed', 'cancelled', 'pending', 'completed'];
    booking_id UUID;
    i INT;
BEGIN
    FOR i IN 1..150 LOOP
        booking_id := gen_random_uuid();

        INSERT INTO hotel_bookings (
            id, org_id, hotel_id, city, checkin_date, checkout_date,
            amount, status, created_at
        )
        VALUES (
            booking_id,
            org_ids[1 + floor(random() * array_length(org_ids, 1))::int],
            'HTL-' || lpad((floor(random() * 500) + 1)::text, 4, '0'),
            cities[1 + floor(random() * array_length(cities, 1))::int],
            CURRENT_DATE - (floor(random() * 60))::int,
            CURRENT_DATE - (floor(random() * 60))::int + (1 + floor(random() * 5))::int,
            round((500 + random() * 15000)::numeric, 2),
            statuses[1 + floor(random() * array_length(statuses, 1))::int],
            -- half the rows land inside the last 30 days, half spread over
            -- the last 6 months, so the WHERE clause has real selectivity
            CASE
                WHEN random() < 0.5
                    THEN now() - (random() * interval '29 days')
                ELSE now() - (interval '31 days' + random() * interval '150 days')
            END
        );

        -- add 0-3 events for roughly two-thirds of bookings
        IF random() < 0.66 THEN
            INSERT INTO booking_events (booking_id, event_type, payload, created_at)
            SELECT
                booking_id,
                (ARRAY['created', 'payment_captured', 'checked_in', 'checked_out', 'cancelled'])
                    [1 + floor(random() * 5)::int],
                jsonb_build_object('source', 'seed', 'note', 'auto-generated event'),
                now() - (random() * interval '60 days')
            FROM generate_series(1, 1 + floor(random() * 3)::int);
        END IF;
    END LOOP;
END $$;
