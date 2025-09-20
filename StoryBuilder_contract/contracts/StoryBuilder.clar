
;; title: StoryBuilder
;; version: 1.0.0
;; summary: A community-driven creative writing system for interactive fiction development
;; description: StoryBuilder allows users to create collaborative stories, add chapters, vote on content, and build interactive fiction together.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant ERR_NOT_FOUND (err u100))
(define-constant ERR_UNAUTHORIZED (err u101))
(define-constant ERR_INVALID_INPUT (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_STORY_LOCKED (err u104))
(define-constant ERR_INSUFFICIENT_VOTES (err u105))

(define-constant MAX_TITLE_LENGTH u100)
(define-constant MAX_DESCRIPTION_LENGTH u500)
(define-constant MAX_CONTENT_LENGTH u2000)
(define-constant MIN_VOTES_TO_LOCK u10)

;; data vars
;;
(define-data-var next-story-id uint u1)
(define-data-var next-chapter-id uint u1)

;; data maps
;;
;; Stories map: story-id -> story data
(define-map stories
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        creator: principal,
        created-at: uint,
        is-collaborative: bool,
        is-locked: bool,
        total-chapters: uint,
        upvotes: uint,
        downvotes: uint
    }
)

;; Chapters map: chapter-id -> chapter data
(define-map chapters
    uint
    {
        story-id: uint,
        title: (string-ascii 100),
        content: (string-ascii 2000),
        author: principal,
        created-at: uint,
        chapter-number: uint,
        upvotes: uint,
        downvotes: uint,
        is-approved: bool
    }
)

;; Story collaborators: story-id + principal -> bool
(define-map story-collaborators
    {story-id: uint, collaborator: principal}
    bool
)

;; Vote tracking: voter + story-id/chapter-id + vote-type -> bool
(define-map story-votes
    {voter: principal, story-id: uint}
    {vote-type: (string-ascii 10)} ;; "up" or "down"
)

(define-map chapter-votes
    {voter: principal, chapter-id: uint}
    {vote-type: (string-ascii 10)} ;; "up" or "down"
)

;; User profiles: principal -> user data
(define-map user-profiles
    principal
    {
        username: (string-ascii 50),
        stories-created: uint,
        chapters-written: uint,
        reputation: uint
    }
)

;; public functions
;;

;; Create a new story
(define-public (create-story (title (string-ascii 100)) (description (string-ascii 500)) (is-collaborative bool))
    (let
        (
            (story-id (var-get next-story-id))
            (caller tx-sender)
        )
        (asserts! (> (len title) u0) ERR_INVALID_INPUT)
        (asserts! (<= (len title) MAX_TITLE_LENGTH) ERR_INVALID_INPUT)
        (asserts! (<= (len description) MAX_DESCRIPTION_LENGTH) ERR_INVALID_INPUT)

        ;; Create the story
        (map-set stories story-id
            {
                title: title,
                description: description,
                creator: caller,
                created-at: block-height,
                is-collaborative: is-collaborative,
                is-locked: false,
                total-chapters: u0,
                upvotes: u0,
                downvotes: u0
            }
        )

        ;; Add creator as collaborator if collaborative
        (if is-collaborative
            (map-set story-collaborators {story-id: story-id, collaborator: caller} true)
            true
        )

        ;; Update user profile
        (update-user-stories-count caller)

        ;; Increment story counter
        (var-set next-story-id (+ story-id u1))

        (ok story-id)
    )
)

;; Add a chapter to a story
(define-public (add-chapter (story-id uint) (title (string-ascii 100)) (content (string-ascii 2000)))
    (let
        (
            (chapter-id (var-get next-chapter-id))
            (caller tx-sender)
            (story-data (unwrap! (map-get? stories story-id) ERR_NOT_FOUND))
        )
        (asserts! (> (len title) u0) ERR_INVALID_INPUT)
        (asserts! (> (len content) u0) ERR_INVALID_INPUT)
        (asserts! (<= (len title) MAX_TITLE_LENGTH) ERR_INVALID_INPUT)
        (asserts! (<= (len content) MAX_CONTENT_LENGTH) ERR_INVALID_INPUT)
        (asserts! (not (get is-locked story-data)) ERR_STORY_LOCKED)

        ;; Check if user can add chapter
        (asserts! (or
            (is-eq caller (get creator story-data))
            (and
                (get is-collaborative story-data)
                (default-to false (map-get? story-collaborators {story-id: story-id, collaborator: caller}))
            )
            (not (get is-collaborative story-data))
        ) ERR_UNAUTHORIZED)

        ;; Create the chapter
        (map-set chapters chapter-id
            {
                story-id: story-id,
                title: title,
                content: content,
                author: caller,
                created-at: block-height,
                chapter-number: (+ (get total-chapters story-data) u1),
                upvotes: u0,
                downvotes: u0,
                is-approved: (or (is-eq caller (get creator story-data)) (not (get is-collaborative story-data)))
            }
        )

        ;; Update story chapter count
        (map-set stories story-id
            (merge story-data {total-chapters: (+ (get total-chapters story-data) u1)})
        )

        ;; Update user profile
        (update-user-chapters-count caller)

        ;; Increment chapter counter
        (var-set next-chapter-id (+ chapter-id u1))

        (ok chapter-id)
    )
)

;; Vote on a story
(define-public (vote-story (story-id uint) (vote-up bool))
    (let
        (
            (caller tx-sender)
            (story-data (unwrap! (map-get? stories story-id) ERR_NOT_FOUND))
            (existing-vote (map-get? story-votes {voter: caller, story-id: story-id}))
            (vote-type (if vote-up "up" "down"))
        )
        ;; Check if user already voted
        (match existing-vote
            prev-vote
            ;; User already voted, update if different
            (if (not (is-eq (get vote-type prev-vote) vote-type))
                (begin
                    (map-set story-votes {voter: caller, story-id: story-id} {vote-type: vote-type})
                    (if vote-up
                        (map-set stories story-id
                            (merge story-data
                                {
                                    upvotes: (+ (get upvotes story-data) u1),
                                    downvotes: (if (> (get downvotes story-data) u0) (- (get downvotes story-data) u1) u0)
                                }
                            )
                        )
                        (map-set stories story-id
                            (merge story-data
                                {
                                    downvotes: (+ (get downvotes story-data) u1),
                                    upvotes: (if (> (get upvotes story-data) u0) (- (get upvotes story-data) u1) u0)
                                }
                            )
                        )
                    )
                    (ok true)
                )
                (ok false) ;; Same vote, no change
            )
            ;; First time voting
            (begin
                (map-set story-votes {voter: caller, story-id: story-id} {vote-type: vote-type})
                (if vote-up
                    (map-set stories story-id
                        (merge story-data {upvotes: (+ (get upvotes story-data) u1)})
                    )
                    (map-set stories story-id
                        (merge story-data {downvotes: (+ (get downvotes story-data) u1)})
                    )
                )
                (ok true)
            )
        )
    )
)

;; Vote on a chapter
(define-public (vote-chapter (chapter-id uint) (vote-up bool))
    (let
        (
            (caller tx-sender)
            (chapter-data (unwrap! (map-get? chapters chapter-id) ERR_NOT_FOUND))
            (existing-vote (map-get? chapter-votes {voter: caller, chapter-id: chapter-id}))
            (vote-type (if vote-up "up" "down"))
        )
        ;; Check if user already voted
        (match existing-vote
            prev-vote
            ;; User already voted, update if different
            (if (not (is-eq (get vote-type prev-vote) vote-type))
                (begin
                    (map-set chapter-votes {voter: caller, chapter-id: chapter-id} {vote-type: vote-type})
                    (if vote-up
                        (map-set chapters chapter-id
                            (merge chapter-data
                                {
                                    upvotes: (+ (get upvotes chapter-data) u1),
                                    downvotes: (if (> (get downvotes chapter-data) u0) (- (get downvotes chapter-data) u1) u0)
                                }
                            )
                        )
                        (map-set chapters chapter-id
                            (merge chapter-data
                                {
                                    downvotes: (+ (get downvotes chapter-data) u1),
                                    upvotes: (if (> (get upvotes chapter-data) u0) (- (get upvotes chapter-data) u1) u0)
                                }
                            )
                        )
                    )
                    (ok true)
                )
                (ok false) ;; Same vote, no change
            )
            ;; First time voting
            (begin
                (map-set chapter-votes {voter: caller, chapter-id: chapter-id} {vote-type: vote-type})
                (if vote-up
                    (map-set chapters chapter-id
                        (merge chapter-data {upvotes: (+ (get upvotes chapter-data) u1)})
                    )
                    (map-set chapters chapter-id
                        (merge chapter-data {downvotes: (+ (get downvotes chapter-data) u1)})
                    )
                )
                (ok true)
            )
        )
    )
)

;; Add collaborator to a story
(define-public (add-collaborator (story-id uint) (collaborator principal))
    (let
        (
            (caller tx-sender)
            (story-data (unwrap! (map-get? stories story-id) ERR_NOT_FOUND))
        )
        (asserts! (is-eq caller (get creator story-data)) ERR_UNAUTHORIZED)
        (asserts! (get is-collaborative story-data) ERR_UNAUTHORIZED)

        (map-set story-collaborators {story-id: story-id, collaborator: collaborator} true)
        (ok true)
    )
)

;; Lock a story (prevent further modifications)
(define-public (lock-story (story-id uint))
    (let
        (
            (caller tx-sender)
            (story-data (unwrap! (map-get? stories story-id) ERR_NOT_FOUND))
        )
        (asserts! (is-eq caller (get creator story-data)) ERR_UNAUTHORIZED)
        (asserts! (>= (get upvotes story-data) MIN_VOTES_TO_LOCK) ERR_INSUFFICIENT_VOTES)

        (map-set stories story-id
            (merge story-data {is-locked: true})
        )
        (ok true)
    )
)

;; Set user profile
(define-public (set-user-profile (username (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (existing-profile (default-to
                {username: "", stories-created: u0, chapters-written: u0, reputation: u0}
                (map-get? user-profiles caller)
            ))
        )
        (asserts! (> (len username) u0) ERR_INVALID_INPUT)
        (asserts! (<= (len username) u50) ERR_INVALID_INPUT)

        (map-set user-profiles caller
            (merge existing-profile {username: username})
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get story by ID
(define-read-only (get-story (story-id uint))
    (map-get? stories story-id)
)

;; Get chapter by ID
(define-read-only (get-chapter (chapter-id uint))
    (map-get? chapters chapter-id)
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (map-get? user-profiles user)
)

;; Check if user is collaborator
(define-read-only (is-collaborator (story-id uint) (user principal))
    (default-to false (map-get? story-collaborators {story-id: story-id, collaborator: user}))
)

;; Get user vote on story
(define-read-only (get-story-vote (story-id uint) (user principal))
    (map-get? story-votes {voter: user, story-id: story-id})
)

;; Get user vote on chapter
(define-read-only (get-chapter-vote (chapter-id uint) (user principal))
    (map-get? chapter-votes {voter: user, chapter-id: chapter-id})
)

;; Get next story ID
(define-read-only (get-next-story-id)
    (var-get next-story-id)
)

;; Get next chapter ID
(define-read-only (get-next-chapter-id)
    (var-get next-chapter-id)
)

;; private functions
;;

;; Update user stories count
(define-private (update-user-stories-count (user principal))
    (let
        (
            (existing-profile (default-to
                {username: "", stories-created: u0, chapters-written: u0, reputation: u0}
                (map-get? user-profiles user)
            ))
        )
        (map-set user-profiles user
            (merge existing-profile
                {
                    stories-created: (+ (get stories-created existing-profile) u1),
                    reputation: (+ (get reputation existing-profile) u5)
                }
            )
        )
    )
)

;; Update user chapters count
(define-private (update-user-chapters-count (user principal))
    (let
        (
            (existing-profile (default-to
                {username: "", stories-created: u0, chapters-written: u0, reputation: u0}
                (map-get? user-profiles user)
            ))
        )
        (map-set user-profiles user
            (merge existing-profile
                {
                    chapters-written: (+ (get chapters-written existing-profile) u1),
                    reputation: (+ (get reputation existing-profile) u2)
                }
            )
        )
    )
)
