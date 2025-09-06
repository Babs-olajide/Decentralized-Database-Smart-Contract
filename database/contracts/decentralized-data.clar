;; Decentralized Database Contract
;; A robust database contract with CRUD operations, access control, and data integrity

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u1001))
(define-constant ERR-NOT-FOUND (err u1002))
(define-constant ERR-ALREADY-EXISTS (err u1003))
(define-constant ERR-INVALID-DATA (err u1004))
(define-constant ERR-ACCESS-DENIED (err u1005))
(define-constant ERR-INVALID-PERMISSION (err u1006))

;; Data Variables
(define-data-var next-record-id uint u1)
(define-data-var total-records uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map records
  { record-id: uint }
  {
    data: (string-ascii 256),
    owner: principal,
    created-at: uint,
    updated-at: uint,
    is-public: bool,
    category: (string-ascii 64),
    metadata: (string-ascii 128)
  }
)

(define-map user-permissions
  { user: principal }
  {
    can-read: bool,
    can-write: bool,
    can-delete: bool,
    is-admin: bool
  }
)

(define-map record-access
  { record-id: uint, user: principal }
  { can-read: bool, can-write: bool }
)

(define-map category-stats
  { category: (string-ascii 64) }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-record (record-id uint))
  (match (map-get? records { record-id: record-id })
    record (ok record)
    ERR-NOT-FOUND
  )
)

(define-read-only (get-user-permissions (user principal))
  (default-to 
    { can-read: false, can-write: false, can-delete: false, is-admin: false }
    (map-get? user-permissions { user: user })
  )
)

(define-read-only (can-access-record (record-id uint) (user principal))
  (match (map-get? records { record-id: record-id })
    record 
      (or 
        (is-eq (get owner record) user)
        (get is-public record)
        (default-to false (get can-read (map-get? record-access { record-id: record-id, user: user })))
        (get is-admin (get-user-permissions user))
      )
    false
  )
)

(define-read-only (get-total-records)
  (var-get total-records)
)

(define-read-only (get-category-count (category (string-ascii 64)))
  (default-to u0 (get count (map-get? category-stats { category: category })))
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Private functions
(define-private (is-contract-owner (user principal))
  (is-eq user CONTRACT-OWNER)
)

(define-private (has-admin-rights (user principal))
  (or 
    (is-contract-owner user)
    (get is-admin (get-user-permissions user))
  )
)

(define-private (can-write-record (record-id uint) (user principal))
  (match (map-get? records { record-id: record-id })
    record
      (or
        (is-eq (get owner record) user)
        (default-to false (get can-write (map-get? record-access { record-id: record-id, user: user })))
        (get is-admin (get-user-permissions user))
      )
    false
  )
)

(define-private (update-category-stats (category (string-ascii 64)) (increment bool))
  (let ((current-count (get-category-count category)))
    (map-set category-stats 
      { category: category }
      { count: (if increment (+ current-count u1) (- current-count u1)) }
    )
  )
)

(define-private (validate-data (data (string-ascii 256)))
  (> (len data) u0)
)

;; Public functions
(define-public (create-record 
  (data (string-ascii 256)) 
  (is-public bool) 
  (category (string-ascii 64))
  (metadata (string-ascii 128))
)
  (let 
    (
      (record-id (var-get next-record-id))
      (user-perms (get-user-permissions tx-sender))
    )
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! (validate-data data) ERR-INVALID-DATA)
    (asserts! (or (get can-write user-perms) (is-contract-owner tx-sender)) ERR-UNAUTHORIZED)
    
    (map-set records
      { record-id: record-id }
      {
        data: data,
        owner: tx-sender,
        created-at: block-height,
        updated-at: block-height,
        is-public: is-public,
        category: category,
        metadata: metadata
      }
    )
    
    (var-set next-record-id (+ record-id u1))
    (var-set total-records (+ (var-get total-records) u1))
    (update-category-stats category true)
    
    (ok record-id)
  )
)

(define-public (update-record 
  (record-id uint) 
  (data (string-ascii 256))
  (metadata (string-ascii 128))
)
  (let ((existing-record (unwrap! (map-get? records { record-id: record-id }) ERR-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! (validate-data data) ERR-INVALID-DATA)
    (asserts! (can-write-record record-id tx-sender) ERR-UNAUTHORIZED)
    
    (map-set records
      { record-id: record-id }
      (merge existing-record {
        data: data,
        updated-at: block-height,
        metadata: metadata
      })
    )
    
    (ok true)
  )
)

(define-public (delete-record (record-id uint))
  (let 
    (
      (existing-record (unwrap! (map-get? records { record-id: record-id }) ERR-NOT-FOUND))
      (user-perms (get-user-permissions tx-sender))
    )
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! 
      (or 
        (is-eq (get owner existing-record) tx-sender)
        (get can-delete user-perms)
        (has-admin-rights tx-sender)
      ) 
      ERR-UNAUTHORIZED
    )
    
    (map-delete records { record-id: record-id })
    (var-set total-records (- (var-get total-records) u1))
    (update-category-stats (get category existing-record) false)
    
    (ok true)
  )
)

(define-public (grant-permissions 
  (user principal) 
  (can-read bool) 
  (can-write bool) 
  (can-delete bool)
  (is-admin bool)
)
  (begin
    (asserts! (has-admin-rights tx-sender) ERR-UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    
    (map-set user-permissions
      { user: user }
      {
        can-read: can-read,
        can-write: can-write,
        can-delete: can-delete,
        is-admin: is-admin
      }
    )
    
    (ok true)
  )
)

(define-public (grant-record-access 
  (record-id uint) 
  (user principal) 
  (can-read bool) 
  (can-write bool)
)
  (let ((record-data (unwrap! (map-get? records { record-id: record-id }) ERR-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! 
      (or 
        (is-eq (get owner record-data) tx-sender)
        (has-admin-rights tx-sender)
      ) 
      ERR-UNAUTHORIZED
    )
    
    (map-set record-access
      { record-id: record-id, user: user }
      { can-read: can-read, can-write: can-write }
    )
    
    (ok true)
  )
)

(define-public (revoke-record-access (record-id uint) (user principal))
  (let ((record-data (unwrap! (map-get? records { record-id: record-id }) ERR-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! 
      (or 
        (is-eq (get owner record-data) tx-sender)
        (has-admin-rights tx-sender)
      ) 
      ERR-UNAUTHORIZED
    )
    
    (map-delete record-access { record-id: record-id, user: user })
    (ok true)
  )
)

(define-public (toggle-record-visibility (record-id uint))
  (let ((existing-record (unwrap! (map-get? records { record-id: record-id }) ERR-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! (can-write-record record-id tx-sender) ERR-UNAUTHORIZED)
    
    (map-set records
      { record-id: record-id }
      (merge existing-record { 
        is-public: (not (get is-public existing-record)),
        updated-at: block-height 
      })
    )
    
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (transfer-record-ownership (record-id uint) (new-owner principal))
  (let ((existing-record (unwrap! (map-get? records { record-id: record-id }) ERR-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! 
      (or 
        (is-eq (get owner existing-record) tx-sender)
        (has-admin-rights tx-sender)
      ) 
      ERR-UNAUTHORIZED
    )
    
    (map-set records
      { record-id: record-id }
      (merge existing-record { 
        owner: new-owner,
        updated-at: block-height 
      })
    )
    
    (ok true)
  )
)

;; Batch operations
(define-public (batch-create-records 
  (records-data (list 10 { data: (string-ascii 256), is-public: bool, category: (string-ascii 64), metadata: (string-ascii 128) }))
)
  (let ((user-perms (get-user-permissions tx-sender)))
    (asserts! (not (var-get contract-paused)) ERR-ACCESS-DENIED)
    (asserts! (or (get can-write user-perms) (is-contract-owner tx-sender)) ERR-UNAUTHORIZED)
    
    (ok (map create-single-record records-data))
  )
)

(define-private (create-single-record (record-data { data: (string-ascii 256), is-public: bool, category: (string-ascii 64), metadata: (string-ascii 128) }))
  (let ((record-id (var-get next-record-id)))
    (map-set records
      { record-id: record-id }
      {
        data: (get data record-data),
        owner: tx-sender,
        created-at: block-height,
        updated-at: block-height,
        is-public: (get is-public record-data),
        category: (get category record-data),
        metadata: (get metadata record-data)
      }
    )
    
    (var-set next-record-id (+ record-id u1))
    (var-set total-records (+ (var-get total-records) u1))
    (update-category-stats (get category record-data) true)
    
    record-id
  )
)

;; Emergency functions
(define-public (emergency-delete-record (record-id uint))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? records { record-id: record-id })) ERR-NOT-FOUND)
    
    (map-delete records { record-id: record-id })
    (var-set total-records (- (var-get total-records) u1))
    
    (ok true)
  )
)

;; Initialize contract with default permissions for owner
(map-set user-permissions
  { user: CONTRACT-OWNER }
  { can-read: true, can-write: true, can-delete: true, is-admin: true }
)