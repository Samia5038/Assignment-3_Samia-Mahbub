# EventHive: Database Design and SQL Queries

## Project Overview

EventHive is a small event booking database built with PostgreSQL. Organizers create events, and users book tickets. The queries show booking history, events with no bookings, available tech events, and ticket sales.

## ERD

[View the EventHive ERD image](https://github.com/Samia5038/Assignment-3_Samia-Mahbub/blob/main/erd.png)

![EventHive ERD](erd.png)

[Open the editable DrawSQL diagram](https://drawsql.app/teams/samia-5/diagrams/eventhive-erd)

The diagram shows the fields, types, keys, constraints and relationships.

```mermaid
erDiagram
    BOOKINGS {
        BIGINT id PK "generated identity, required"
        BIGINT event_id FK "events.id, required, delete restricted"
        BIGINT attendee_id FK "users.id, required, delete restricted"
        INTEGER tickets_booked "required, at least one"
        NUMERIC total_price "NUMERIC(12,2), required, fixed at booking time, zero or more"
        TEXT status "required, default confirmed; confirmed or cancelled"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now, refreshed on update"
    }

    EVENTS {
        BIGINT id PK "generated identity, required"
        TEXT title "required, not unique"
        TEXT description "required"
        TEXT category "required"
        TIMESTAMPTZ date "required"
        TEXT location "required"
        INTEGER total_seats "required, greater than zero"
        INTEGER available_seats "required, zero to total_seats, new events start full"
        NUMERIC price "NUMERIC(10,2), required, zero or more"
        BIGINT organizer_id FK "users.id, required, delete restricted"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now, refreshed on update"
    }

    USERS {
        BIGINT id PK "generated identity, required"
        TEXT name "required"
        TEXT email UK "required, unique"
        TEXT password "required, hashed"
        TEXT role "required, default attendee; attendee or organizer"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now, refreshed on update"
    }

    USERS ||--o{ EVENTS : "1:N users organize events; N:1 events have organizer"
    USERS ||--o{ BOOKINGS : "1:N users make bookings; N:1 bookings have attendee"
    EVENTS ||--o{ BOOKINGS : "1:N events receive bookings; N:1 bookings are for event"
```

## Tables

| Table | Main columns |
|---|---|
| `users` | `id`, `name`, `email`, `password`, `role`, `created_at`, `updated_at` |
| `events` | `id`, `title`, `description`, `category`, `date`, `location`, `total_seats`, `available_seats`, `price`, `organizer_id`, `created_at`, `updated_at` |
| `bookings` | `id`, `event_id`, `attendee_id`, `tickets_booked`, `total_price`, `status`, `created_at`, `updated_at` |

## Table Relationships

| Relationship | Forward | Reverse | Foreign key |
|---|:---:|:---:|---|
| User organizes events | 1:N | N:1 | `events.organizer_id` |
| User makes bookings | 1:N | N:1 | `bookings.attendee_id` |
| Event receives bookings | 1:N | N:1 | `bookings.event_id` |

A user can attend many events, and an event can have many attendees. This M:N relationship is shown through `bookings`.

## Design Considerations

- Each table has an identity primary key. `updated_at` changes when a row is updated.
- Email is unique. Passwords are stored as hashes.
- Role is `attendee` by default or `organizer`. Booking status is `confirmed` by default or `cancelled`.
- Event titles can repeat.
- Seat counts stay between zero and the total seats. New events start with all seats available.
- Prices cannot be negative, and a booking must have at least one ticket.
- An organizer cannot book their own event.
- Booking tickets checks seat availability and saves the price at booking time.
- Cancelling a confirmed booking restores the seats and keeps the booking row.
- Cancelled bookings are not included in confirmed sales or revenue.

## queries.sql Explanation

All four queries are in [`queries.sql`](queries.sql), in order. Each query has a comment label.

### Query 1: INNER JOIN

Requirement:
Show every booking with the attendee and event details, including cancelled bookings. Sort by booking ID.

Expected columns: `booking_id`, `attendee_name`, `event_id`, `event_title`, `tickets_booked`, `total_price`, `status`.

Explanation:
The bookings table joins to users through `attendee_id` and to events through `event_id`. Both joins use `INNER JOIN`. No status filter is used, so cancelled bookings are included. The results are sorted by booking ID.

### Query 2: NOT EXISTS

Requirement:
Find events that have never had a booking.

Expected columns: `event_id`, `title`, `category`.

Explanation:
For each event, `NOT EXISTS` checks whether a booking row points to it. An event with only cancelled bookings still has booking history, so it is not shown.

### Query 3: WHERE

Requirement:
Find tech events with available seats that start at or after 1 February 2027, 09:00 (+06).

Expected columns: `event_id`, `title`, `available_seats`, `price`.

Explanation:
The query checks the category, available seats and fixed timestamp with `WHERE` and `AND`. It sorts by event date and then event ID.

### Query 4: GROUP BY and HAVING

Requirement:
Show confirmed booking counts, tickets sold and revenue for events with more than two confirmed bookings.

Expected columns: `event_id`, `title`, `confirmed_bookings`, `tickets_sold`, `revenue`.

Explanation:
`WHERE` removes cancelled bookings before grouping. `GROUP BY event ID` keeps events with the same title separate. `COUNT` counts confirmed bookings, and `SUM` adds tickets and booking totals. `HAVING` keeps events with more than two confirmed bookings. Results are ordered by revenue from highest to lowest, then event ID.

## How to Run

Create an empty PostgreSQL database. Run these files in order:

1. [`schema.sql`](schema.sql)
2. [`sample-data.sql`](sample-data.sql)
3. [`queries.sql`](queries.sql)

`sample-data.sql` is for testing and is separate from `queries.sql`.

## Key Features

- Three tables with keys and constraints
- Seat checks when booking and seat restoration when cancelling
- Booking total saved at booking time
- Queries use `INNER JOIN`, `NOT EXISTS`, `WHERE`, `GROUP BY`, `HAVING`, `COUNT` and `SUM`
- Sample data has 5 users, 7 events and 15 bookings

## Viva Video

Add your publicly accessible video link here: `<add your video link here>`

## Conclusion

EventHive stores event and booking information and shows it with four SQL queries.
