;; Community Engagement Contract
;; Handles event planning, resident communication, and community building

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-EVENT-NOT-FOUND (err u501))
(define-constant ERR-EVENT-ALREADY-EXISTS (err u502))
(define-constant ERR-INVALID-INPUT (err u503))
(define-constant ERR-EVENT-FULL (err u504))
(define-constant ERR-ALREADY-REGISTERED (err u505))
(define-constant ERR-EVENT-PAST (err u506))
(define-constant ERR-ANNOUNCEMENT-NOT-FOUND (err u507))

;; Data Variables
(define-data-var next-event-id uint u1)
(define-data-var next-announcement-id uint u1)
(define-data-var next-feedback-id uint u1)

;; Data Maps
(define-map community-events
  { event-id: uint }
  {
    title: (string-ascii 200),
    description: (string-ascii 1000),
    event-type: (string-ascii 50),
    organizer-id: uint,
    location: (string-ascii 200),
    event-date: uint,
    start-time: uint,
    end-time: uint,
    max-attendees: uint,
    current-attendees: uint,
    registration-required: bool,
    registration-deadline: (optional uint),
    cost: uint,
    status: (string-ascii 20),
    created-date: uint,
    tags: (list 10 (string-ascii 50)),
    photos: (list 5 (string-ascii 100)),
    is-recurring: bool,
    recurrence-pattern: (string-ascii 50)
  }
)

(define-map event-registrations
  { event-id: uint, resident-id: uint }
  {
    registration-date: uint,
    status: (string-ascii 20),
    attended: bool,
    feedback-rating: (optional uint),
    feedback-comments: (string-ascii 500)
  }
)

(define-map community-announcements
  { announcement-id: uint }
  {
    title: (string-ascii 200),
    content: (string-ascii 2000),
    announcement-type: (string-ascii 50),
    priority: uint,
    author-id: uint,
    target-audience: (string-ascii 100),
    created-date: uint,
    expiry-date: (optional uint),
    is-active: bool,
    read-count: uint,
    tags: (list 5 (string-ascii 50))
  }
)

(define-map resident-feedback
  { feedback-id: uint }
  {
    resident-id: uint,
    feedback-type: (string-ascii 50),
    category: (string-ascii 50),
    subject: (string-ascii 200),
    content: (string-ascii 1000),
    rating: uint,
    submitted-date: uint,
    status: (string-ascii 20),
    response: (string-ascii 1000),
    response-date: (optional uint),
    is-anonymous: bool
  }
)

(define-map community-rewards
  { resident-id: uint }
  {
    total-points: uint,
    events-attended: uint,
    feedback-submitted: uint,
    community-contributions: uint,
    current-level: uint,
    achievements: (list 20 (string-ascii 100)),
    last-activity-date: uint
  }
)

(define-map resident-communications
  { sender-id: uint, recipient-id: uint, message-id: uint }
  {
    subject: (string-ascii 200),
    message: (string-ascii 1000),
    sent-date: uint,
    read-date: (optional uint),
    message-type: (string-ascii 50),
    is-read: bool
  }
)

(define-map community-polls
  { poll-id: uint }
  {
    title: (string-ascii 200),
    description: (string-ascii 500),
    creator-id: uint,
    options: (list 10 (string-ascii 200)),
    votes: (list 10 uint),
    created-date: uint,
    end-date: uint,
    is-active: bool,
    total-votes: uint,
    is-anonymous: bool
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-community-manager)
  ;; Simplified - in real implementation would check against management system
  true
)

(define-private (is-resident (resident-id uint))
  ;; Simplified - in real implementation would check against student management contract
  true
)

(define-private (is-event-organizer (event-id uint) (organizer-id uint))
  (match (map-get? community-events { event-id: event-id })
    event-data (is-eq (get organizer-id event-data) organizer-id)
    false
  )
)

;; Utility Functions
(define-private (calculate-reward-points (activity-type (string-ascii 50)))
  (if (is-eq activity-type "event-attendance")
    u10
    (if (is-eq activity-type "feedback-submission")
      u5
      (if (is-eq activity-type "event-organization")
        u25
        u1
      )
    )
  )
)

;; Public Functions

;; Create community event
(define-public (create-event
  (title (string-ascii 200))
  (description (string-ascii 1000))
  (event-type (string-ascii 50))
  (organizer-id uint)
  (location (string-ascii 200))
  (event-date uint)
  (start-time uint)
  (end-time uint)
  (max-attendees uint)
  (registration-required bool)
  (registration-deadline (optional uint))
  (cost uint)
  (tags (list 10 (string-ascii 50)))
  (is-recurring bool)
  (recurrence-pattern (string-ascii 50))
)
  (let ((event-id (var-get next-event-id)))
    (asserts! (or (is-community-manager) (is-resident organizer-id)) ERR-NOT-AUTHORIZED)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len event-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len location) u0) ERR-INVALID-INPUT)
    (asserts! (> event-date block-height) ERR-INVALID-INPUT)
    (asserts! (< start-time end-time) ERR-INVALID-INPUT)
    (asserts! (> max-attendees u0) ERR-INVALID-INPUT)

    (map-set community-events
      { event-id: event-id }
      {
        title: title,
        description: description,
        event-type: event-type,
        organizer-id: organizer-id,
        location: location,
        event-date: event-date,
        start-time: start-time,
        end-time: end-time,
        max-attendees: max-attendees,
        current-attendees: u0,
        registration-required: registration-required,
        registration-deadline: registration-deadline,
        cost: cost,
        status: "scheduled",
        created-date: block-height,
        tags: tags,
        photos: (list),
        is-recurring: is-recurring,
        recurrence-pattern: recurrence-pattern
      }
    )

    ;; Award points to organizer
    (award-points organizer-id "event-organization")

    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

;; Register for event
(define-public (register-for-event (event-id uint) (resident-id uint))
  (let ((event-data (unwrap! (map-get? community-events { event-id: event-id }) ERR-EVENT-NOT-FOUND)))
    (asserts! (is-resident resident-id) ERR-NOT-AUTHORIZED)
    (asserts! (< (get current-attendees event-data) (get max-attendees event-data)) ERR-EVENT-FULL)
    (asserts! (> (get event-date event-data) block-height) ERR-EVENT-PAST)
    (asserts! (is-none (map-get? event-registrations { event-id: event-id, resident-id: resident-id })) ERR-ALREADY-REGISTERED)

    ;; Check registration deadline if applicable
    (match (get registration-deadline event-data)
      deadline (asserts! (< block-height deadline) ERR-EVENT-PAST)
      true
    )

    (map-set event-registrations
      { event-id: event-id, resident-id: resident-id }
      {
        registration-date: block-height,
        status: "registered",
        attended: false,
        feedback-rating: none,
        feedback-comments: ""
      }
    )

    ;; Update event attendee count
    (map-set community-events
      { event-id: event-id }
      (merge event-data {
        current-attendees: (+ (get current-attendees event-data) u1)
      })
    )

    (ok true)
  )
)

;; Mark attendance for event
(define-public (mark-attendance (event-id uint) (resident-id uint))
  (let (
    (event-data (unwrap! (map-get? community-events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    (registration-data (unwrap! (map-get? event-registrations { event-id: event-id, resident-id: resident-id }) ERR-ALREADY-REGISTERED))
  )
    (asserts! (or (is-community-manager) (is-event-organizer event-id (get organizer-id event-data))) ERR-NOT-AUTHORIZED)
    (asserts! (not (get attended registration-data)) ERR-ALREADY-REGISTERED)

    (map-set event-registrations
      { event-id: event-id, resident-id: resident-id }
      (merge registration-data { attended: true })
    )

    ;; Award attendance points
    (award-points resident-id "event-attendance")

    (ok true)
  )
)

;; Submit event feedback
(define-public (submit-event-feedback
  (event-id uint)
  (resident-id uint)
  (rating uint)
  (comments (string-ascii 500))
)
  (let ((registration-data (unwrap! (map-get? event-registrations { event-id: event-id, resident-id: resident-id }) ERR-EVENT-NOT-FOUND)))
    (asserts! (is-resident resident-id) ERR-NOT-AUTHORIZED)
    (asserts! (get attended registration-data) ERR-INVALID-INPUT)
    (asserts! (<= rating u5) ERR-INVALID-INPUT)
    (asserts! (> rating u0) ERR-INVALID-INPUT)
    (asserts! (is-none (get feedback-rating registration-data)) ERR-ALREADY-REGISTERED)

    (map-set event-registrations
      { event-id: event-id, resident-id: resident-id }
      (merge registration-data {
        feedback-rating: (some rating),
        feedback-comments: comments
      })
    )

    (ok true)
  )
)

;; Create community announcement
(define-public (create-announcement
  (title (string-ascii 200))
  (content (string-ascii 2000))
  (announcement-type (string-ascii 50))
  (priority uint)
  (author-id uint)
  (target-audience (string-ascii 100))
  (expiry-date (optional uint))
  (tags (list 5 (string-ascii 50)))
)
  (let ((announcement-id (var-get next-announcement-id)))
    (asserts! (is-community-manager) ERR-NOT-AUTHORIZED)
    (asserts! (> (len title) u0) ERR-INVALID-INPUT)
    (asserts! (> (len content) u0) ERR-INVALID-INPUT)
    (asserts! (> (len announcement-type) u0) ERR-INVALID-INPUT)
    (asserts! (<= priority u5) ERR-INVALID-INPUT)
    (asserts! (> (len target-audience) u0) ERR-INVALID-INPUT)

    (map-set community-announcements
      { announcement-id: announcement-id }
      {
        title: title,
        content: content,
        announcement-type: announcement-type,
        priority: priority,
        author-id: author-id,
        target-audience: target-audience,
        created-date: block-height,
        expiry-date: expiry-date,
        is-active: true,
        read-count: u0,
        tags: tags
      }
    )

    (var-set next-announcement-id (+ announcement-id u1))
    (ok announcement-id)
  )
)

;; Submit community feedback
(define-public (submit-feedback
  (resident-id uint)
  (feedback-type (string-ascii 50))
  (category (string-ascii 50))
  (subject (string-ascii 200))
  (content (string-ascii 1000))
  (rating uint)
  (is-anonymous bool)
)
  (let ((feedback-id (var-get next-feedback-id)))
    (asserts! (is-resident resident-id) ERR-NOT-AUTHORIZED)
    (asserts! (> (len feedback-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len category) u0) ERR-INVALID-INPUT)
    (asserts! (> (len subject) u0) ERR-INVALID-INPUT)
    (asserts! (> (len content) u0) ERR-INVALID-INPUT)
    (asserts! (<= rating u5) ERR-INVALID-INPUT)
    (asserts! (> rating u0) ERR-INVALID-INPUT)

    (map-set resident-feedback
      { feedback-id: feedback-id }
      {
        resident-id: resident-id,
        feedback-type: feedback-type,
        category: category,
        subject: subject,
        content: content,
        rating: rating,
        submitted-date: block-height,
        status: "submitted",
        response: "",
        response-date: none,
        is-anonymous: is-anonymous
      }
    )

    ;; Award feedback points
    (award-points resident-id "feedback-submission")

    (var-set next-feedback-id (+ feedback-id u1))
    (ok feedback-id)
  )
)

;; Respond to feedback
(define-public (respond-to-feedback
  (feedback-id uint)
  (response (string-ascii 1000))
)
  (let ((feedback-data (unwrap! (map-get? resident-feedback { feedback-id: feedback-id }) ERR-ANNOUNCEMENT-NOT-FOUND)))
    (asserts! (is-community-manager) ERR-NOT-AUTHORIZED)
    (asserts! (> (len response) u0) ERR-INVALID-INPUT)
    (asserts! (is-eq (get status feedback-data) "submitted") ERR-INVALID-INPUT)

    (map-set resident-feedback
      { feedback-id: feedback-id }
      (merge feedback-data {
        status: "responded",
        response: response,
        response-date: (some block-height)
      })
    )

    (ok true)
  )
)

;; Award points to resident
(define-private (award-points (resident-id uint) (activity-type (string-ascii 50)))
  (let (
    (points (calculate-reward-points activity-type))
    (current-rewards (default-to
      {
        total-points: u0,
        events-attended: u0,
        feedback-submitted: u0,
        community-contributions: u0,
        current-level: u1,
        achievements: (list),
        last-activity-date: block-height
      }
      (map-get? community-rewards { resident-id: resident-id })
    ))
  )
    (let (
      (new-total-points (+ (get total-points current-rewards) points))
      (new-level (+ (/ new-total-points u100) u1))
    )
      (map-set community-rewards
        { resident-id: resident-id }
        (merge current-rewards {
          total-points: new-total-points,
          events-attended: (if (is-eq activity-type "event-attendance")
                             (+ (get events-attended current-rewards) u1)
                             (get events-attended current-rewards)),
          feedback-submitted: (if (is-eq activity-type "feedback-submission")
                                (+ (get feedback-submitted current-rewards) u1)
                                (get feedback-submitted current-rewards)),
          community-contributions: (if (is-eq activity-type "event-organization")
                                     (+ (get community-contributions current-rewards) u1)
                                     (get community-contributions current-rewards)),
          current-level: new-level,
          last-activity-date: block-height
        })
      )
    )
  )
)

;; Cancel event
(define-public (cancel-event (event-id uint) (reason (string-ascii 500)))
  (let ((event-data (unwrap! (map-get? community-events { event-id: event-id }) ERR-EVENT-NOT-FOUND)))
    (asserts! (or (is-community-manager) (is-event-organizer event-id (get organizer-id event-data))) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status event-data) "completed")) ERR-INVALID-INPUT)
    (asserts! (> (len reason) u0) ERR-INVALID-INPUT)

    (map-set community-events
      { event-id: event-id }
      (merge event-data { status: "cancelled" })
    )

    (ok true)
  )
)

;; Read-only Functions

;; Get community event
(define-read-only (get-community-event (event-id uint))
  (map-get? community-events { event-id: event-id })
)

;; Get event registration
(define-read-only (get-event-registration (event-id uint) (resident-id uint))
  (map-get? event-registrations { event-id: event-id, resident-id: resident-id })
)

;; Get community announcement
(define-read-only (get-community-announcement (announcement-id uint))
  (map-get? community-announcements { announcement-id: announcement-id })
)

;; Get resident feedback
(define-read-only (get-resident-feedback (feedback-id uint))
  (map-get? resident-feedback { feedback-id: feedback-id })
)

;; Get community rewards
(define-read-only (get-community-rewards (resident-id uint))
  (map-get? community-rewards { resident-id: resident-id })
)

;; Get next event ID
(define-read-only (get-next-event-id)
  (var-get next-event-id)
)

;; Check if event is active
(define-read-only (is-event-active (event-id uint))
  (match (map-get? community-events { event-id: event-id })
    event-data (and
      (not (is-eq (get status event-data) "cancelled"))
      (not (is-eq (get status event-data) "completed"))
      (> (get event-date event-data) block-height)
    )
    false
  )
)

;; Check if resident is registered for event
(define-read-only (is-registered-for-event (event-id uint) (resident-id uint))
  (is-some (map-get? event-registrations { event-id: event-id, resident-id: resident-id }))
)
