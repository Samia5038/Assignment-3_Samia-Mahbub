# EventHive: Database Design and SQL Queries

## Project Overview

EventHive is a small event booking database built with PostgreSQL. Organizers create events, and users book tickets. The queries show booking history, events with no bookings, available tech events, and ticket sales.

## ERD

[View the EventHive ERD](https://drawsql.app/teams/samia-5/diagrams/eventhive-erd)

The diagram shows the fields, types, keys, constraints and relationships.

```mermaid
erDiagram
    USERS {
        BIGINT id PK "generated identity"
        TEXT name "required"
        TEXT email UK "required"
        TEXT password "required, hashed"
        TEXT role "required, default attendee; attendee or organizer"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now"
    }

    EVENTS {
        BIGINT id PK "generated identity"
        TEXT title "required, not unique"
        TEXT description "required"
        TEXT category "required"
        TIMESTAMPTZ date "required"
        TEXT location "required"
        INTEGER total_seats "required, greater than zero"
        INTEGER available_seats "required, zero to total_seats"
        NUMERIC price "NUMERIC(10,2), required, zero or more"
        BIGINT organizer_id FK "users.id, required"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now"
    }

    BOOKINGS {
        BIGINT id PK "generated identity"
        BIGINT event_id FK "events.id, required"
        BIGINT attendee_id FK "users.id, required"
        INTEGER tickets_booked "required, at least one"
        NUMERIC total_price "NUMERIC(12,2), required, fixed at booking time"
        TEXT status "required, default confirmed; confirmed or cancelled"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now"
    }

    USERS ||--o{ EVENTS : "organizes / has organizer"
    USERS ||--o{ BOOKINGS : "makes / has attendee"
    EVENTS ||--o{ BOOKINGS : "receives / is for"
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

## Queries

All four queries are in [`queries.sql`](queries.sql).

1. **Booking history:** Joins the three tables with `INNER JOIN` and sorts by booking ID. Cancelled bookings are included.
2. **Events never booked:** Uses `NOT EXISTS`. An event with only cancelled bookings still has booking history.
3. **Available tech events:** Finds tech events with free seats from 1 February 2027, 09:00 (+06), sorted by date and ID.
4. **Sales and revenue:** Uses confirmed bookings, groups by event, and keeps events with more than two bookings. `COUNT` and `SUM` show the totals.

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
