# EventHive Event Booking System

## Project Overview

EventHive is a PostgreSQL database for event bookings. It stores users, events and bookings. It also keeps track of available seats and ticket sales.

## Design Considerations

- The database has three tables: users, events and bookings.
- Users can be attendees or organizers. Both roles can book tickets.
- An organizer cannot book their own event.
- Event titles are not unique.
- A user can book the same event more than once.
- A booking keeps the ticket price from the time it was made.
- Cancelling a booking returns the seats and keeps the booking row.
- Passwords are stored as hashes.
- Each table has created_at and updated_at timestamps.

## Database Tables

### Users Table

Stores attendees and organizers.

| Field | Type | Rules |
|---|---|---|
| id | BIGINT | Primary key, generated identity |
| name | TEXT | Required |
| email | TEXT | Required, unique |
| password | TEXT | Required, hashed |
| role | TEXT | Required, defaults to attendee; attendee or organizer |
| created_at | TIMESTAMPTZ | Required, defaults to now |
| updated_at | TIMESTAMPTZ | Required, defaults to now; refreshed on update |

### Events Table

Stores event details and available seats.

| Field | Type | Rules |
|---|---|---|
| id | BIGINT | Primary key, generated identity |
| title | TEXT | Required, not unique |
| description | TEXT | Required |
| category | TEXT | Required |
| date | TIMESTAMPTZ | Required |
| location | TEXT | Required |
| total_seats | INTEGER | Required, greater than zero |
| available_seats | INTEGER | Required, from zero to total_seats; new events start with all seats available |
| price | NUMERIC(10,2) | Required, zero or more |
| organizer_id | BIGINT | Required, foreign key to users; delete restricted |
| created_at | TIMESTAMPTZ | Required, defaults to now |
| updated_at | TIMESTAMPTZ | Required, defaults to now; refreshed on update |

### Bookings Table

Stores ticket bookings and their status.

| Field | Type | Rules |
|---|---|---|
| id | BIGINT | Primary key, generated identity |
| event_id | BIGINT | Required, foreign key to events; delete restricted |
| attendee_id | BIGINT | Required, foreign key to users; delete restricted |
| tickets_booked | INTEGER | Required, at least one |
| total_price | NUMERIC(12,2) | Required, fixed at booking time |
| status | TEXT | Required, defaults to confirmed; confirmed or cancelled |
| created_at | TIMESTAMPTZ | Required, defaults to now |
| updated_at | TIMESTAMPTZ | Required, defaults to now; refreshed on update |

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User organizes events | 1:N | N:1 | A user can organize many events. Each event has one organizer. |
| User makes bookings | 1:N | N:1 | A user can make many bookings. Each booking has one attendee. |
| Event receives bookings | 1:N | N:1 | An event can have many bookings. Each booking is for one event. |
| Users and events through bookings | M:N | M:N | A user can book many events, and an event can have many users. Bookings connect them. |

## ERD

[View the EventHive ERD](https://drawsql.app/teams/samia-5/diagrams/eventhive-erd)

The diagram shows the tables, fields, keys and relationships.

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
        NUMERIC total_price "NUMERIC(12,2), required, booking-time total"
        TEXT status "required, default confirmed; confirmed or cancelled"
        TIMESTAMPTZ created_at "required, default now"
        TIMESTAMPTZ updated_at "required, default now"
    }

    USERS ||--o{ EVENTS : "organizes / has organizer"
    USERS ||--o{ BOOKINGS : "makes / has attendee"
    EVENTS ||--o{ BOOKINGS : "receives / is for"
```

## queries.sql Explanation

### Query 1: INNER JOIN

Shows every booking with the attendee and event names. Cancelled bookings are included.

### Query 2: NOT EXISTS

Finds events with no booking history. A cancelled booking still counts as history.

### Query 3: WHERE

Finds tech events with available seats that start at or after the fixed cutoff time.

### Query 4: GROUP BY and HAVING

Counts confirmed bookings and tickets and adds their totals for each event. It shows events with more than two confirmed bookings.

## How to Run

Create an empty PostgreSQL database. Run these files in order in that database:

1. `schema.sql`
2. `sample-data.sql`
3. `queries.sql`

`sample-data.sql` is for testing. It is separate from `queries.sql`.

## Key Features

- Three tables with primary keys, foreign keys and CHECK constraints
- Seat checks when booking tickets and seat restoration when cancelling
- Booking totals keep the ticket price from the time of booking
- Queries use INNER JOIN, NOT EXISTS, WHERE, GROUP BY, HAVING, COUNT and SUM
- Sample data has 5 users, 7 events and 15 bookings

## Viva Video

Viva video link: `<add your video link here>`

## Conclusion

EventHive uses users, events and bookings to track ticket sales and event attendance.
