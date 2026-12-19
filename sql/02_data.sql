USE se2230_mcq;

-- 4. Sample inputs
CREATE TEMPORARY TABLE seed_course_input (
    course_id INT PRIMARY KEY, course_code VARCHAR(30), course_name VARCHAR(150),
    description TEXT, instructor_id INT, academic_title VARCHAR(100), topic_name VARCHAR(150)
) ENGINE=InnoDB;
INSERT INTO seed_course_input
    (course_id, course_code, course_name, description, instructor_id, academic_title, topic_name) VALUES
    (1, 'DB201', 'Relational Database Design', 'Keys, dependencies and relational design.', 1, 'Professor', 'Relational databases'),
    (2, 'NET201', 'Computer Networks', 'Transport, addressing and subnetting.', 2, 'Associate Professor', 'Computer networks'),
    (3, 'ARC201', 'Computer Architecture', 'Processor datapaths and memory behavior.', 3, 'Assistant Professor', 'Computer architecture'),
    (4, 'OS201', 'Operating Systems', 'Processes, scheduling and virtual memory.', 4, 'Lecturer', 'Operating systems'),
    (5, 'DS201', 'Data Structures', 'Linear structures and search trees.', 5, 'Professor', 'Data structures'),
    (6, 'ALG201', 'Algorithms', 'Complexity, graphs and problem solving.', 6, 'Associate Professor', 'Algorithms'),
    (7, 'DIG201', 'Digital Logic', 'Boolean logic and sequential circuits.', 7, 'Assistant Professor', 'Digital logic'),
    (8, 'EMB201', 'Embedded Systems', 'Microcontroller peripherals and interrupts.', 8, 'Lecturer', 'Embedded systems'),
    (9, 'C201', 'Systems Programming in C', 'Pointers, storage and types.', 9, 'Professor', 'C programming'),
    (10, 'SWE201', 'Software Engineering', 'Requirements, interfaces and version control.', 10, 'Associate Professor', 'Software engineering'),
    (11, 'MEM201', 'Memory Systems', 'Caches, main memory and locality.', 11, 'Assistant Professor', 'Memory systems'),
    (12, 'MAT201', 'Discrete Mathematics', 'Sets, graphs and counting.', 12, 'Lecturer', 'Discrete mathematics'),
    (13, 'STA201', 'Probability for Engineers', 'Random variables and expectation.', 13, 'Professor', 'Probability'),
    (14, 'NUM201', 'Numerical Methods', 'Approximation and iterative solvers.', 14, 'Associate Professor', 'Numerical methods'),
    (15, 'LA201', 'Linear Algebra', 'Matrices, rank and vector spaces.', 15, 'Assistant Professor', 'Linear algebra'),
    (16, 'CMP201', 'Compiler Design', 'Tokens, parsing and intermediate code.', 16, 'Lecturer', 'Compilers'),
    (17, 'CON201', 'Concurrent Programming', 'Threads and synchronization.', 17, 'Professor', 'Concurrency'),
    (18, 'TST201', 'Software Testing', 'Test design and coverage.', 18, 'Associate Professor', 'Software testing'),
    (19, 'IR201', 'Information Retrieval', 'Indexes and retrieval evaluation.', 19, 'Assistant Professor', 'Information retrieval'),
    (20, 'DST201', 'Distributed Systems', 'Communication, replication and clocks.', 20, 'Lecturer', 'Distributed systems'),
    (21, 'DB301', 'Applied Database Design', 'Schema design workshop.', 1, 'Professor', NULL),
    (22, 'NET301', 'Network Protocols', NULL, 2, 'Associate Professor', NULL),
    (23, 'ARC301', 'Processor Design', 'Datapath and control design.', 3, 'Assistant Professor', NULL),
    (24, 'OS301', 'Systems Laboratory', NULL, 4, 'Lecturer', NULL);

CREATE TEMPORARY TABLE seed_question_input (
    question_id INT PRIMARY KEY,
    pool_id INT NOT NULL,
    topic_id INT NOT NULL,
    second_topic INT,
    difficulty_level VARCHAR(10) NOT NULL,
    question_text TEXT NOT NULL,
    correct_no INT NOT NULL,
    option_1 TEXT NOT NULL, option_2 TEXT NOT NULL,
    option_3 TEXT NOT NULL, option_4 TEXT NOT NULL
) ENGINE=InnoDB;

INSERT INTO seed_question_input (question_id, pool_id, topic_id, second_topic, difficulty_level, question_text, correct_no, option_1, option_2, option_3, option_4) VALUES
    (1, 1, 1, NULL, 'easy', 'Which constraint identifies each row of a relation?', 1, 'Primary key', 'Column default', 'Foreign key alone', 'Sort order'),
    (2, 1, 1, NULL, 'medium', 'A student may enroll in many courses and a course may have many students. Which design records the enrollment date?', 2, 'One date on each student', 'A junction table keyed by student and course', 'One date on each course', 'One column per student in Course'),
    (3, 21, 1, NULL, 'hard', 'A nontrivial dependency X -> Y holds. What must be true of X for the relation to satisfy BCNF?', 3, 'X contains exactly one attribute', 'Y is a prime attribute', 'X is a superkey', 'X is always a foreign key'),
    (4, 2, 2, NULL, 'easy', 'Which transport protocol provides an ordered byte stream?', 4, 'UDP', 'IP', 'ARP', 'TCP'),
    (5, 2, 2, NULL, 'medium', 'How many IPv4 addresses are in a /27 subnet, including reserved addresses?', 1, '32', '16', '30', '64'),
    (6, 22, 2, 20, 'hard', 'Which field lets a receiving host deliver a UDP datagram to an application socket?', 2, 'Time to live', 'Destination port', 'Header checksum alone', 'Source MAC address'),
    (7, 3, 3, NULL, 'easy', 'Which register normally holds the address of the next instruction to fetch?', 3, 'Status register', 'Stack top value', 'Program counter', 'Instruction opcode'),
    (8, 3, 3, NULL, 'medium', 'In a five-stage pipeline, a load followed by an instruction that needs its result creates which dependency?', 4, 'Write after write', 'Write after read', 'No data dependency', 'Read after write'),
    (9, 23, 3, 11, 'hard', 'A byte-addressed cache has 32-byte blocks. How many address bits select a byte within a block?', 1, '5', '4', '6', '32'),
    (10, 4, 4, NULL, 'easy', 'What does a scheduler select from the ready queue?', 2, 'A virtual page size', 'A process or thread to run', 'A disk sector number', 'A source file to compile'),
    (11, 4, 4, NULL, 'medium', 'Which event occurs when a process accesses a virtual page that is valid but has no resident frame?', 3, 'An arithmetic overflow', 'An unconditional context switch to the same process', 'A page fault', 'A cache write hit'),
    (12, 24, 4, 17, 'hard', 'Two threads update a shared counter. What does a mutex provide around the update?', 4, 'A larger time slice', 'Automatic page replacement', 'A private copy of every file', 'Mutual exclusion'),
    (13, 5, 5, NULL, 'easy', 'Which operation removes the newest element from a stack?', 1, 'Pop', 'Enqueue', 'Peek', 'Append'),
    (14, 5, 5, NULL, 'medium', 'Which traversal lists keys of a binary search tree in ascending order?', 2, 'Pre-order', 'In-order', 'Post-order', 'Level-order'),
    (15, 25, 5, 6, 'hard', 'Which property makes a queue suitable for breadth-first search?', 3, 'Sorted by key', 'Last in, first out', 'First in, first out', 'Random access by weight'),
    (16, 6, 6, NULL, 'easy', 'What is the worst-case search time of binary search on a sorted array of n elements?', 4, 'O(1)', 'O(n log n)', 'O(n squared)', 'O(log n)'),
    (17, 6, 6, NULL, 'medium', 'Which algorithm finds shortest paths from one source when all edge weights are nonnegative?', 1, 'Dijkstra', 'Kruskal', 'Depth-first search in all cases', 'Merge sort'),
    (18, 26, 6, NULL, 'hard', 'Which design technique stores solutions to overlapping subproblems?', 2, 'Linear probing', 'Dynamic programming', 'Round-robin scheduling', 'Lexical analysis'),
    (19, 7, 7, NULL, 'easy', 'Which two-input gate outputs 1 exactly when its inputs differ?', 3, 'AND', 'NOR', 'XOR', 'XNOR'),
    (20, 7, 7, NULL, 'medium', 'How many select bits are required by an 8-to-1 multiplexer?', 4, '2', '4', '8', '3'),
    (21, 27, 7, 3, 'hard', 'What does an edge-triggered D flip-flop capture at its active clock edge?', 1, 'The D input', 'The inverse of Q in all cases', 'The clock frequency', 'The previous two inputs'),
    (22, 8, 8, NULL, 'easy', 'Which peripheral can periodically interrupt a microcontroller without software delay loops?', 2, 'GPIO output latch alone', 'Hardware timer', 'A constant in flash', 'The linker'),
    (23, 8, 8, NULL, 'medium', 'Which interface uses SCL and SDA?', 3, 'UART', 'SPI', 'I2C', 'Parallel RGB'),
    (24, 28, 8, 9, 'hard', 'For memory-mapped I/O in C, which qualifier makes each specified register access observable to the compiler?', 4, 'static', 'inline', 'restrict', 'volatile'),
    (25, 9, 9, NULL, 'easy', 'What does the C operator & return when applied to a variable with an address?', 1, 'Its address', 'Its stored byte count', 'Its alignment only', 'Its bitwise complement'),
    (26, 9, 9, NULL, 'medium', 'Which C library function returns zero-initialized allocated storage?', 2, 'malloc', 'calloc', 'realloc in every case', 'free'),
    (27, 29, 9, NULL, 'hard', 'For int a[10], which expression points one element past the end?', 3, 'a + 9', '&a[0] + 1', 'a + 10', 'a - 1'),
    (28, 10, 10, NULL, 'easy', 'Which artifact records a change to a requirement together with its reason?', 4, 'A machine opcode', 'A cache line', 'A thread ID', 'A change log'),
    (29, 10, 10, NULL, 'medium', 'What is a merge conflict in version control?', 1, 'Changes that the merge tool cannot reconcile automatically', 'Any commit that creates a branch', 'A missing executable permission', 'A failed DNS lookup'),
    (30, 30, 10, 18, 'hard', 'Which test checks that cooperating modules obey their interface contracts?', 2, 'An instruction decode test only', 'An integration test', 'A typography review', 'A compiler token count'),
    (31, 11, 11, NULL, 'easy', 'Which storage typically holds recently accessed main-memory blocks close to the CPU?', 3, 'Boot firmware only', 'An I/O cable', 'Cache', 'A source file'),
    (32, 11, 11, NULL, 'medium', 'Accessing nearby array elements illustrates which property?', 4, 'Mutual exclusion', 'Priority inversion', 'Lexical scope', 'Spatial locality'),
    (33, 31, 11, 3, 'hard', 'A cache has 64 lines and 32 bytes per line. What is its data capacity?', 1, '2048 bytes', '1024 bytes', '4096 bytes', '96 bytes'),
    (34, 12, 12, NULL, 'easy', 'What is the number of subsets of a set with four elements?', 2, '8', '16', '4', '24'),
    (35, 12, 12, NULL, 'medium', 'In an undirected graph, what does the sum of vertex degrees equal?', 3, 'The number of vertices', 'The number of components', 'Twice the number of edges', 'Half the number of edges'),
    (36, 32, 12, NULL, 'hard', 'Which property requires a relation to contain (x, x) for every x in its underlying set?', 4, 'Symmetry', 'Antisymmetry', 'Transitivity', 'Reflexivity'),
    (37, 13, 13, NULL, 'easy', 'What is the probability of tails on a fair coin toss?', 1, '1/2', '1/4', '1', '0'),
    (38, 13, 13, NULL, 'medium', 'For independent events of probabilities 0.2 and 0.5, what is the probability both occur?', 2, '0.7', '0.1', '0.3', '0.4'),
    (39, 33, 13, 12, 'hard', 'What is the expected value of a fair six-sided die with faces 1 through 6?', 3, '3', '4', '3.5', '6'),
    (40, 14, 14, NULL, 'easy', 'Which method repeatedly halves a sign-changing interval for a continuous function?', 4, 'Gaussian elimination', 'Trapezoidal integration', 'Forward difference', 'Bisection'),
    (41, 14, 14, NULL, 'medium', 'What information does Newton iteration for one variable ordinarily use in addition to the function value?', 1, 'The derivative', 'The data type of the root', 'The period of the function', 'The integral over all real numbers'),
    (42, 34, 14, NULL, 'hard', 'For y prime = 2 and step size 0.1, what increase in y does one explicit Euler step give?', 2, '0.05', '0.2', '2.1', '20'),
    (43, 15, 15, NULL, 'easy', 'Which matrix leaves every compatible vector unchanged under multiplication?', 3, 'The zero matrix', 'Every diagonal matrix', 'The identity matrix', 'Every symmetric matrix'),
    (44, 15, 15, NULL, 'medium', 'What is the determinant of a diagonal matrix with diagonal entries 2, 3 and 4?', 4, '9', '14', '12', '24'),
    (45, 35, 15, NULL, 'hard', 'What is the rank of a matrix whose columns are all zero?', 1, '0', '1', 'Its number of rows', 'Its number of columns'),
    (46, 16, 16, NULL, 'easy', 'Which compiler phase groups characters into tokens?', 2, 'Register allocation', 'Lexical analysis', 'Linking', 'Instruction scheduling'),
    (47, 16, 16, NULL, 'medium', 'What does a parser typically construct from a sequence of tokens?', 3, 'A page table', 'A network route', 'A syntax tree', 'A process queue'),
    (48, 36, 16, 6, 'hard', 'Replacing a literal expression 3 * 4 with 12 at compile time is called what?', 4, 'Loop unrolling', 'Deadlock avoidance', 'Dynamic dispatch', 'Constant folding'),
    (49, 17, 17, NULL, 'easy', 'Which primitive lets one thread wait until another signals that work is available?', 1, 'A semaphore', 'A clock divider alone', 'An instruction mnemonic', 'A type alias'),
    (50, 17, 17, NULL, 'medium', 'Two threads each hold a lock and wait forever for the other lock. What has happened?', 2, 'Successful preemption', 'Deadlock', 'A compulsory cache miss', 'Tail recursion'),
    (51, 37, 17, 4, 'hard', 'Which operation can perform a read, an addition and a write as one indivisible step?', 3, 'An ordinary three-statement sequence', 'A compiler comment', 'Atomic fetch-and-add', 'A nonblocking socket read'),
    (52, 18, 18, NULL, 'easy', 'Which testing technique selects values at and near the limits of an input range?', 4, 'Loop interchange', 'Register renaming', 'Packet switching', 'Boundary value analysis'),
    (53, 18, 18, NULL, 'medium', 'A test passes, a change is made, and the same test now fails. What kind of fault may it reveal?', 1, 'A regression', 'A guaranteed hardware failure', 'A new requirement by definition', 'A type of index'),
    (54, 38, 18, 10, 'hard', 'For the condition n > 0, which pair exercises both outcomes?', 2, '1 and 2', '0 and 1', '-2 and -1', '0 and -1'),
    (55, 19, 19, NULL, 'easy', 'Which index maps terms to lists of matching documents?', 3, 'A page table', 'A stack frame', 'An inverted index', 'An export table'),
    (56, 19, 19, NULL, 'medium', 'A search returns 10 documents, of which 8 are relevant. What is its precision?', 4, '0.2', '1.25', '8.0', '0.8'),
    (57, 39, 19, 13, 'hard', 'A collection has 20 relevant documents and a query retrieves 5 of them. What is recall?', 1, '0.25', '0.75', '4.0', '0.05'),
    (58, 20, 20, NULL, 'easy', 'What is replication in a distributed storage system?', 2, 'Running every request on one thread', 'Keeping copies of data on multiple nodes', 'Using a single file descriptor', 'Sorting a log alphabetically'),
    (59, 20, 20, NULL, 'medium', 'Which concept concerns whether a service can keep responding when a component fails?', 3, 'Lexical scoping', 'Instruction encoding', 'Fault tolerance', 'Static linking'),
    (60, 40, 20, 2, 'hard', 'What does idempotence mean for a request?', 4, 'Every response has identical latency', 'It always uses UDP', 'It can only execute once', 'Repeating it has the same intended effect as applying it once');

-- 5. Sample data
DELIMITER //
CREATE PROCEDURE load_phase2_sample() MODIFIES SQL DATA
BEGIN
    DECLARE v_safe_updates INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET SESSION sql_safe_updates = v_safe_updates;
        RESIGNAL;
    END;
    SET v_safe_updates = @@SESSION.sql_safe_updates;
    SET SESSION sql_safe_updates = 0;
    START TRANSACTION;

    INSERT INTO se2230_mcq_normalization.enrollment_flat
        (student_id, student_number, course_id, course_code, course_name, description, instructor_id, academic_title, enroll_date)
    WITH RECURSIVE students(n) AS (
        SELECT 0 UNION ALL SELECT n + 1 FROM students WHERE n < 39
    ), slots(course_offset, day_offset) AS (
        SELECT 0, 0 UNION ALL SELECT 1, 2 UNION ALL SELECT 9, 4
    )
    SELECT 101 + s.n, CONCAT('S', 26001 + s.n), c.course_id, c.course_code, c.course_name,
           c.description, c.instructor_id, c.academic_title, ADDDATE('2026-09-07', MOD(3 * s.n + slot.day_offset, 17))
    FROM students AS s CROSS JOIN slots AS slot
    JOIN seed_course_input AS c ON c.course_id = 1 + MOD(5 * s.n + slot.course_offset, 24);

    INSERT INTO users (user_id, first_name, last_name, email, password_hash) VALUES
        (1, 'Ada', 'Acar', 'demo001@example.invalid', 'scrypt:32768:8:1$TBduYUNNoL3PFt0a$c734bb9408975ba076c1c41cfe02d07deeb966cd5a8b4b98e1986df71f8ac17c5b9f82f114b920c4ea77c669b7f1eaeb25143c756a3a80f237349236c5add874'),
        (2, 'Mert', 'Ekin', 'demo002@example.invalid', 'scrypt:32768:8:1$uCGW21VfANO7SiKB$be8a3b2e77e45540099c9373b17203c86960de976a262694547674741617a31657dd1a6e5f60b40682cf69a0e0a827aa77c9be46a553e3f081f016638426659d'),
        (3, 'Ela', 'Kurt', 'demo003@example.invalid', 'scrypt:32768:8:1$eIobIcGYssIktPSE$1357aa24d79a8395bc945de6c8774f779b174f3b828d83af66e7aae4a623a8cdceff0bba411bd7602a88624944abd5f6474df6df5c2113d6191a6ca45e5db7a5'),
        (4, 'Deniz', 'Aksoy', 'demo004@example.invalid', 'scrypt:32768:8:1$Y1crPggmiNOCsfgd$70f07086e1dcf4219c6e7f24b3457119c7b220244d79a57d385a1f361e6f14132a66cca78575e15f3cced9851cf685c59d4a2369fc3058833b8bf65f8eaae052'),
        (5, 'Selin', 'Ergin', 'demo005@example.invalid', 'scrypt:32768:8:1$CUkQ1sBTQKNLLRhe$bb916d2d3a6c872fc7ad577f9b3dc39c0071d5276286da369a689c15670e76878308a930228c502beec2ce08bb9bd3eef9799c8d6d1795c945ec17a843774194'),
        (6, 'Eren', 'Onat', 'demo006@example.invalid', 'scrypt:32768:8:1$0wYd1e52szgpT14n$a2dfd79913fc71fc7b80f12feec375e8d15eaf3dcb8e16c3fbe6cc6fdfe49626d7928ad08e2f30e31f09837a24ca85c5a8b27bc8eb43afa2b8df2418fe289de7'),
        (7, 'Duru', 'Alkan', 'demo007@example.invalid', 'scrypt:32768:8:1$WsW6ciY02pRpCAFW$ad9513992f6994a8eb4b29c532d2be7b38ff895bb2137f3fa695986c8f24ec074ff4b11db3381d038f8f84beb99cf6fc9954b62290348ea6ea1adb56515ab47f'),
        (8, 'Can', 'Erol', 'demo008@example.invalid', 'scrypt:32768:8:1$zC2mqEyjHFGL3J04$b91ebf7354f685b3b44aa0f003d24ad155f53fafea22ba8bf44e8f7917acc7679b8a80006cf3fdb7029f983c7a3a9c130dedf92c1409a464983c40cdce56d2a1'),
        (9, 'Mina', 'Ozen', 'demo009@example.invalid', 'scrypt:32768:8:1$lXtN4oKQ0Bd8Bg6m$c944ac2406c4cb37bd2cd54b1c28b09835d73c85f1d11d9ae76feb827f6db73d813d05f9e38e7f8c6490b99f0d2463e44a389348212de0d589b5c9f30f030fa8'),
        (10, 'Efe', 'Aydin', 'demo010@example.invalid', 'scrypt:32768:8:1$72hR9PzOL3L1Zq4M$18dc49635b887477d26bbc7e1b72ed1d0186b81f62b19d66500f1db04a15aa12fe5c09a8355b265f3a767264baed637ed799824088d373f84182dea814a4e2b7'),
        (11, 'Lina', 'Guler', 'demo011@example.invalid', 'scrypt:32768:8:1$F4AKyY91GXIHJ1qi$158cfdbf3f5b2dc7c81f2095a4ed69e810816c33b09bd4b8f1e577039107fdae755384c310576eb1242b78ff6c8415046c2c1f17fc4cc64b36d25cf19d26d7d1'),
        (12, 'Bora', 'Sari', 'demo012@example.invalid', 'scrypt:32768:8:1$BIRVssHbEpP52sgo$3ed331ece52cae81b36adbc8f3fe71b4ef810d64ffad567a3f01e4c752d3761cf9ddfada567c5c30fb92ab0f30630947791f01c58f85f21628402b0d8b218e99'),
        (13, 'Aylin', 'Bayar', 'demo013@example.invalid', 'scrypt:32768:8:1$eZwe0iFCCxpEDabY$d05731e5fb36f873f8a98421be19f654acb18442847053be788e768c3f62160814ab5d56b67acb98022cc342e73be289a03daedc2b03a330001f66308605a247'),
        (14, 'Kerem', 'Inan', 'demo014@example.invalid', 'scrypt:32768:8:1$cIsu7q4DmGEYvFNH$254f006757e8e72bde793f8f4c9f809cdd63134ec6fbc31cf08b1cb2f299099e90b135c21f89cdc7b0cb42959f18e3543781eb92c908b2184cde4f38304ab89b'),
        (15, 'Ipek', 'Tekin', 'demo015@example.invalid', 'scrypt:32768:8:1$87hGiQhvcyqCGxCd$58ac8120f5000c248065495592c8209db39cc546a24e6365df7ae3fec85c3935a3e0663c3e2a087578df9f809ee7322d01d931f6986712f0abc81676816e4b7c'),
        (16, 'Emir', 'Demir', 'demo016@example.invalid', 'scrypt:32768:8:1$w8BZoGK8uIQgxtWM$701d551de7b241e70a8d6c0ec224f9806fa9fb3b28c8c0225313b66195e629a6ed54ecdd51e06694ae3bcb362ddace8bb6c6caf59529e4dbe1a94f083fd7c146'),
        (17, 'Ceren', 'Kaya', 'demo017@example.invalid', 'scrypt:32768:8:1$ON3TyESeFdBSBStQ$44445f8f6261b11a2914ed3876178893c6ec0b0bfe6088cc881200294903e24363ee441d506fa3b2465d4d660585b5f15fd33dc832bb9897c2ae8ff041bc9afb'),
        (18, 'Aras', 'Yilmaz', 'demo018@example.invalid', 'scrypt:32768:8:1$gNUz6wTyaxzyYOI1$67e57ac3315f5563c3f05a5abfa7d3ef43ba3e87147b80531f9ac58c5aac2cbcf941a4eac3c607adbae3a1c3690c8c9f7e878b9d9bb64eced0f0b39bac590345'),
        (19, 'Ece', 'Deniz', 'demo019@example.invalid', 'scrypt:32768:8:1$t23SyHaKEltT5NsE$59ae19e782de95c56fcff20afb2eee3d5b276fe34a471e59737b1f67e02bb7c25e489d2dc6339babf885c6695747ef0287076f8aa14b91e71aaa033848295b5f'),
        (20, 'Onur', 'Kilic', 'demo020@example.invalid', 'scrypt:32768:8:1$3YDXn3a4puUW6wzT$5f7f2039763ead1f3df216040ac2e9e9f7c4b71674ad767c5d1a2d727191943c5424811428c856b89871f4cdb76620fe5a2edafc233d89ab6ca8d8b288682c95'),
        (101, 'Ada', 'Aydin', 'demo101@example.invalid', 'scrypt:32768:8:1$dzSWC9f5q6NDc6BV$9db416f260be4dffabaea3ac959bb12f85d0fde52d40776405c143e08562e74f92a71bff339ac542194b6a4d92c4ef4a6c71348c2eccff84ad4f6e37d93a674f'),
        (102, 'Mert', 'Guler', 'demo102@example.invalid', 'scrypt:32768:8:1$z6qE4IKZH8JciUCH$77621612a0840c8cc1512f332d24c56ae02ae29d4a8e48ab07d69e8edd5cc7458c3770b34c9720ec375917e3cd1d28e40df5b8bdd1b56ee5f2e2e1b87cdb3ba9'),
        (103, 'Ela', 'Sari', 'demo103@example.invalid', 'scrypt:32768:8:1$mS9eaz4EKehEQY2Z$ee4954402e770805682ff911cc7f6ac51e88be0e8bbbb1590a8b7d0a81d192543cbf0c2723c0a0c2070b3f44c4ae0f70535b2f0184cfe7478e912f6fd08c0363'),
        (104, 'Deniz', 'Bayar', 'demo104@example.invalid', 'scrypt:32768:8:1$JmR93DPFHo1WCQoK$043897af1d3b43dfa10d6e0d8a2945052a21c0e354a9383da9524153889e579ff45c5487c866530fc671dd4b4d2ddb3d34801caf1516d89cb2130dacc4a94373'),
        (105, 'Selin', 'Inan', 'demo105@example.invalid', 'scrypt:32768:8:1$QBhzxZJ8kfcygC5g$b7e29b74b3ee80e8a956290f39a70009ec388df8aea6df1e3e069bb3ced0a62cc7549db732aea43a756264c081afed2b81a7c5b988cc9a849304b3e7c75c9438'),
        (106, 'Eren', 'Tekin', 'demo106@example.invalid', 'scrypt:32768:8:1$3cUMOuDROfCYU6Uu$5bc5b93bd0f3578f7d4ec68ed29c47927bc7fde5d9c86fb8755712cb2a2959562d475a0253826a16a85baca377c2451a64a38992dca4d3f0900ba16d3655aef7'),
        (107, 'Duru', 'Demir', 'demo107@example.invalid', 'scrypt:32768:8:1$ZDHSU76pi0ZOAR2e$2752b4ec8601e6e04b6f658e5ba58bb40e57de61549dd4fcc6a1f30f4417f3345acc43b9475368d24304f2e2a23246b7cafd72b07a1a4b7acd576f58b2f0b30a'),
        (108, 'Can', 'Kaya', 'demo108@example.invalid', 'scrypt:32768:8:1$6MEiWbCOfYKPVrBG$a5a60f934294f974652e65327901195b6170cf8f1555110e9148b595b099aec28c2238f7f4d3a8ec49a147b46cbadc36f33bb164ec4901470e4c4f995ad10c5f'),
        (109, 'Mina', 'Yilmaz', 'demo109@example.invalid', 'scrypt:32768:8:1$mWwVrMLMycCBue4u$15ab2baba91e266618c5104b1853051fa36242abba0bff3ac93d2b109f92e6dd231e49f158e0e2cba4e98b18462e422dace8554856201f7ab561cd237642e049'),
        (110, 'Efe', 'Deniz', 'demo110@example.invalid', 'scrypt:32768:8:1$rt0d22NNShb1NzkQ$15ee86f0800fda97ff51501d6080c847537f27d9ed4d50952860a78fdc8245308df1b78704ab7885156a8a12a7bdb98978ec8e6e76de95c34ccb55b24b351343'),
        (111, 'Lina', 'Kilic', 'demo111@example.invalid', 'scrypt:32768:8:1$YzNBOUMEhLZrep2r$7fb2f5f70167f3c7f4d9654e9a06e042e49fbdc41cda7ab876905dc4a214cde7390062d76e61ec07e7eb4a21e2e617c483863f216c05f817743dc990d294367f'),
        (112, 'Bora', 'Acar', 'demo112@example.invalid', 'scrypt:32768:8:1$l724ASVAtL1Mg4iG$856f91981170777ac50156b43202489abdee0318b0db65b1f153e905dbdc9738ea3e13ee3e92d74205eba99b904172e6267bf019e1eb216f37b664ab4caae993'),
        (113, 'Aylin', 'Ekin', 'demo113@example.invalid', 'scrypt:32768:8:1$bbyVtmT6xWSKUYE2$bfcd60f1afebd9ff495dc5faff4572f105ae1896f05925c1024260e902052c7603f2d83aaf270b13466fbc0ca0ba6be9436458116b8cd762061e215d565e3206'),
        (114, 'Kerem', 'Kurt', 'demo114@example.invalid', 'scrypt:32768:8:1$VcIB4O2t3RLieAAy$2d433f5f099302efe548e0af5a75ed5682231f67feedab33d713ea66e14041176ae391aec839372fb8e2455e1308a5595d58b9a0d06021e8e655317744e09584'),
        (115, 'Ipek', 'Aksoy', 'demo115@example.invalid', 'scrypt:32768:8:1$eNVGFOEQkKEKVSv5$6b0b43b90ed0ec803cc49049ac5a9304f8d19212fbb8bf219f7913e0aa5b8c9572c3ae6bd5b785e42a0e7bf897f3f771ba6cee14b49ce08d8698acbe5a9ad5f3'),
        (116, 'Emir', 'Ergin', 'demo116@example.invalid', 'scrypt:32768:8:1$cMjqdvfNlT0nKhIo$cbbfb0aee2420d0ac7d6c5da66a33e0c2bab483bf4e5181e2d174b64e398118c09437d32886d1a20a6eba9deb84c93a002db5b30e94055b2b533e6e8a6df0c71'),
        (117, 'Ceren', 'Onat', 'demo117@example.invalid', 'scrypt:32768:8:1$ZBBmEHdOuaweTLra$65a75bdfb7569282dbe2f5415f387db72052b9aff196b28198b1b9f19d62f540d96791da5d87e7fc5b37cc6a62e8f230f28e90a69031c9498a02918e4c3bd5a6'),
        (118, 'Aras', 'Alkan', 'demo118@example.invalid', 'scrypt:32768:8:1$oXQ8Ra9ziFu7zD3t$75008d1308929ba97699d715746b926a77a27b67a0d652b0be48a7e73b2075b564386775739879a8fa6dbb359b8b6593ebff7f6143baf128c34f94e28b32b7da'),
        (119, 'Ece', 'Erol', 'demo119@example.invalid', 'scrypt:32768:8:1$qQ4N2TnjZ40pbVzw$838d3e120f01356885707f097d37a359a1e1d46473d3d27c358a6d0ac5c3287d470b40e4e6126acd07ad1a34d5271dbafdb7062eb42bc484b67e47b2708974f9'),
        (120, 'Onur', 'Ozen', 'demo120@example.invalid', 'scrypt:32768:8:1$xzrUWQHeQ8ONLj03$df8d44f3a5b2a30326cd27299a90a44a86d1f05ab4689ce9b6162682ae5b494a7bdcc2b4de4b076902c1689c0a76dff12b071a592d1b651427ddb03d3080f419'),
        (121, 'Ada', 'Deniz', 'demo121@example.invalid', 'scrypt:32768:8:1$qu4uSBaVyBX0nNaS$5e02c35158ad3197a411a2de76a59d12686739e6e2ae94ffce4cd11ee8d8f96bd881f1b93eba5bc9a9d3b7f0b139c5e5736f40c7ea10b652302224dad637af97'),
        (122, 'Mert', 'Kilic', 'demo122@example.invalid', 'scrypt:32768:8:1$NbrSTd2MW4teuaVn$de1c200aef9e9a76484b41c267c3046259a619d00fb4f8f6a7e7571a007294d90f2c99ecaacd76cbcc003250521f00de833fa74b0d3f2ee2f5bcf0b02037e960'),
        (123, 'Ela', 'Acar', 'demo123@example.invalid', 'scrypt:32768:8:1$7odGjGuDE3MbG5JG$16abda13e535edade33e5674160dd4dcf650902aca621076fd643c75c4da027135a9d9c4e29d45ec68a89cfdf71889e6b2610b62557db7807ff3d0ddaab9bcff'),
        (124, 'Deniz', 'Ekin', 'demo124@example.invalid', 'scrypt:32768:8:1$p7pxqENxcxVaV1If$57098fb424b557b28472a689146be9c9e676d87ff47cb267687c18b250668bbc65022d89c38a07b4d5b0e0683ab5c36685f84bce90baf1d9c042bf464772e241'),
        (125, 'Selin', 'Kurt', 'demo125@example.invalid', 'scrypt:32768:8:1$Bw1GRdIbmxVeAslh$bb0bf10bfca3735abec56e558417e19802c753cee165b7eb5b89934a4cdb6e324a9b551c3572fd029e2584fcdff1f4102115da20ebfb33cba85c2585da589139'),
        (126, 'Eren', 'Aksoy', 'demo126@example.invalid', 'scrypt:32768:8:1$qpxd67gj4nhb1ME0$25890404c483aad26bd2a8469a1febb2364c38e638deba7490bccef804970dae9ed605935285c39fb1e9bed6d361f3289edddcd1532079eed9736ce136268176'),
        (127, 'Duru', 'Ergin', 'demo127@example.invalid', 'scrypt:32768:8:1$WfTZk0uEuEa2oix7$71a54255bdc4f6b5d79c03f6668a77d72d055fd30c469b0319f95733320274c4ed8618d5b6251248ac4832ef73b5859cc1e0af99982d704f1f047c352f09ac6d'),
        (128, 'Can', 'Onat', 'demo128@example.invalid', 'scrypt:32768:8:1$sE5ZIrGmnHikx72F$93033070f02c1f12231204d5102fe8de62efd5cd956ca19f7409020816c9ffc43e2d9609e23587608022b8c8c6de2458812ecabd341262234d8050c8ef8b68a3'),
        (129, 'Mina', 'Alkan', 'demo129@example.invalid', 'scrypt:32768:8:1$oMGSV4VQIHxwwIGh$2316a8580b95b8ba6f4d376b8e5bde4ed44bc7a971329f5aa0ebe4b009f239e2f440eb0b8e2e243b6f385fb480cc09831718e3b506fbbf44954ec1b0503d7284'),
        (130, 'Efe', 'Erol', 'demo130@example.invalid', 'scrypt:32768:8:1$bKuTOJAmlDOvS3Io$da82d7d93241131044f3c4ee514dbab2da9386e7137d7c8a1b6239a8ea5c3e61901a289a185118c9a103fd1a4e832b69490d807e4cfa47940b4613c9454942f3'),
        (131, 'Lina', 'Ozen', 'demo131@example.invalid', 'scrypt:32768:8:1$RxWvQjSsaKV1zPQR$396f51d464c090f5db4f552fd1cbe4250f17d0e734d1e322aed99d1740be6dff1826601f8cd3a860f589c7002f544f1be244884c9b7902d6239309c8d28a4d1e'),
        (132, 'Bora', 'Aydin', 'demo132@example.invalid', 'scrypt:32768:8:1$BzUUc0W8q7LrCXAz$c0dc8d67abd16963e8a0cd99e8fb7a91bb71d214014f64fadd280da7425b38bf5a454b2ad4bd520cc843c8351c4dbbf0f66afdf632c963c68cd77de03ba087f0'),
        (133, 'Aylin', 'Guler', 'demo133@example.invalid', 'scrypt:32768:8:1$yM3K9soy3M74j64Y$9ca6bad5a407874fce1bdea3f6e2df53506127d39ee02a02c5bd46bee30e5136ce37829e2e82fee2fb679ef6920a75435c180c171eef092f1269067f880bda9f'),
        (134, 'Kerem', 'Sari', 'demo134@example.invalid', 'scrypt:32768:8:1$o3ay4ORMY8sV54hE$26a52d032ae9c8e998b4bcf76f3796c2a0ec51ae12673286a3577d5fbc4fb87b11cff03ccb10ce2b44acfc96569fef7a09a3ac6932c20af9f37a00caaba0b6f3'),
        (135, 'Ipek', 'Bayar', 'demo135@example.invalid', 'scrypt:32768:8:1$0wxGCAZLFnc3R0FR$0884a21cd8c3f869933452548f402c75564a1b0153db9893d9071e6223448d09d7392b37859c9b6ef3fcf681cec7e25fe651afdd1b04bae5ce52709c85f5ff82'),
        (136, 'Emir', 'Inan', 'demo136@example.invalid', 'scrypt:32768:8:1$kvAGQPYuTUq4zX59$f86f596ebd0c1d72bf8eb4467fd94f1eb0e0b0a608b637ccc385401792cb26e00af70ff0341d1d72f437ba1beb0e12c019a103cdf978da7a55d0fb0f7119c3ee'),
        (137, 'Ceren', 'Tekin', 'demo137@example.invalid', 'scrypt:32768:8:1$KoJgVJ8phE822Pa3$043190a681cb86430a67b13f4bc0c57eb23115278becbb7c3d5ef87972ae8b414cee4e0e0aa766c5adac50f85032af022a64402b9a25741f7cc839b68b774a6e'),
        (138, 'Aras', 'Demir', 'demo138@example.invalid', 'scrypt:32768:8:1$ppRGISxz1a6yl4sc$d2214442db53fc5ff447f98a0af7c04a9357af07410c5cdbb0376199905b8b8ab4eaa4cb589f7f9788f60249902ab081147d0952af8197738377fb4b4cc0f6c3'),
        (139, 'Ece', 'Kaya', 'demo139@example.invalid', 'scrypt:32768:8:1$l9WUN3W1vP9Wz1aN$3d9d02f66344cb2ffde22599a29d84ac6a6a5874948a258e01065812ebdb2d6d3e4f508ac408b51d68b4aa240b3cf45f033ae38ce0cbacc65ddec49096752395'),
        (140, 'Onur', 'Yilmaz', 'demo140@example.invalid', 'scrypt:32768:8:1$KaxSaEscFIQuDBMv$5d03d63051e2ffd54f5c5966972a7303595c7b085022664c7f809a614fd425521cd67cd3c8cc13a01f651d2fd196838f64ef769e56e25cd2bc02ce912ec5a74d');

    INSERT INTO instructor (user_id, academic_title)
    SELECT DISTINCT instructor_id, academic_title FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO student (user_id, student_number)
    SELECT DISTINCT student_id, student_number FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO course (course_id, course_code, course_name, description, instructor_id)
    SELECT DISTINCT course_id, course_code, course_name, description, instructor_id
    FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO enrollment (student_id, course_id, enroll_date)
    SELECT DISTINCT student_id, course_id, enroll_date FROM se2230_mcq_normalization.enrollment_flat;

    INSERT INTO topic (topic_id, topic_name, description)
    SELECT course_id, topic_name, description FROM seed_course_input WHERE topic_name IS NOT NULL;

    INSERT INTO question_pool (pool_id, pool_name, creation_date, instructor_id)
    SELECT t.topic_id, CONCAT(t.topic_name, ' foundations'), '2026-08-18 09:00:00', t.topic_id
    FROM topic AS t
    UNION ALL
    SELECT 20 + t.topic_id, CONCAT(t.topic_name, ' applications'), '2026-09-03 10:00:00', t.topic_id
    FROM topic AS t;

    INSERT INTO question (question_id, question_text, difficulty_level, pool_id)
    SELECT question_id, question_text, difficulty_level, pool_id FROM seed_question_input;

    INSERT INTO question_topic (question_id, topic_id)
    SELECT question_id, topic_id FROM seed_question_input;

    INSERT INTO question_topic (question_id, topic_id)
    SELECT question_id, second_topic FROM seed_question_input WHERE second_topic IS NOT NULL;

    INSERT INTO choice (question_id, choice_no, choice_text, is_correct)
    WITH RECURSIVE slot (n) AS (
        SELECT 1 UNION ALL SELECT n + 1 FROM slot WHERE n < 4
    )
    SELECT q.question_id, slot.n,
           CASE slot.n WHEN 1 THEN q.option_1 WHEN 2 THEN q.option_2
                       WHEN 3 THEN q.option_3 ELSE q.option_4 END,
           (slot.n = q.correct_no)
    FROM seed_question_input AS q CROSS JOIN slot;

    INSERT INTO test (test_id, course_id, title, duration_minutes, start_date, end_date)
    SELECT course_id, course_id, CONCAT(course_code, ' skills quiz'), 30 + 5 * MOD(course_id, 4),
           '2026-12-01 09:00:00', '2026-12-03 12:00:00'
    FROM course
    UNION ALL
    SELECT 100 + course_id, course_id, CONCAT(course_code, ' practice quiz'), 20,
           CASE WHEN MOD(course_id, 2) = 0 THEN '2026-11-24 09:00:00' ELSE '2026-12-08 09:00:00' END,
           CASE WHEN MOD(course_id, 2) = 0 THEN '2026-11-25 17:00:00' ELSE '2026-12-09 17:00:00' END
    FROM course;

    INSERT INTO test_question (test_id, question_id, points, `position`)
    WITH items(test_offset, question_slot, points, item_position) AS (
        SELECT 0, 1, 2.50, 1 UNION ALL
        SELECT 0, 2, 3.50, 2 UNION ALL
        SELECT 0, 3, 4.00, 3 UNION ALL
        SELECT 100, 1, 4.00, 1 UNION ALL
        SELECT 100, 3, 6.00, 2
    )
    SELECT c.course_id + i.test_offset, q.question_id, i.points, i.item_position
    FROM course AS c JOIN question_pool AS p ON p.instructor_id = c.instructor_id
    JOIN question AS q ON q.pool_id = p.pool_id
    JOIN items AS i ON i.question_slot = 1 + MOD(q.question_id - 1, 3);

    UPDATE test SET status = 'published'
    WHERE test_id BETWEEN 1 AND 24 OR (test_id BETWEEN 101 AND 124 AND MOD(course_id, 2) = 0);
    UPDATE test SET status = 'closed' WHERE test_id BETWEEN 101 AND 124 AND MOD(course_id, 2) = 0;

    INSERT INTO attempt (attempt_id, student_id, test_id, start_time)
    SELECT n, student_id, course_id,
           CASE WHEN MOD(n, 10) = 0 THEN '2026-12-03 11:53:00'
                ELSE TIMESTAMPADD(MINUTE, MOD(n, 45), '2026-12-02 09:00:00') END
    FROM (
        SELECT ROW_NUMBER() OVER (ORDER BY student_id, course_id) AS n, student_id, course_id
        FROM enrollment
    ) AS numbered;

    INSERT INTO attempt_answer (attempt_id, question_id, choice_no, answered_at)
    SELECT a.attempt_id, tq.question_id,
           CASE WHEN MOD(a.attempt_id, 7) = 0 THEN MOD(ch.choice_no, 4) + 1
                WHEN MOD(a.attempt_id, 7) = 1 THEN ch.choice_no
                WHEN MOD(a.attempt_id + tq.`position`, 3) = 0 THEN MOD(ch.choice_no, 4) + 1
                ELSE ch.choice_no END,
           TIMESTAMPADD(MINUTE, tq.`position`, a.start_time)
    FROM attempt AS a JOIN test_question AS tq ON tq.test_id = a.test_id
    JOIN choice AS ch ON ch.question_id = tq.question_id AND ch.is_correct = 1
    WHERE MOD(a.attempt_id, 13) <> 0 AND (MOD(a.attempt_id, 4) <> 0 OR tq.`position` < 3);

    UPDATE attempt SET submit_time = TIMESTAMPADD(MINUTE, 5, start_time), status = 'submitted'
    WHERE attempt_id BETWEEN 1 AND 120 AND MOD(attempt_id, 5) <> 0;
    CALL expire_due_attempts('2026-12-04 00:00:00');

    -- 6. Pre-commit checks
    CALL assert_phase2_integrity();
    IF EXISTS (SELECT 1 FROM v_table_counts WHERE row_count < 20)
       OR NOT EXISTS (SELECT 1 FROM v_table_counts WHERE row_count >= 200) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sample row thresholds were not met.';
    END IF;
    IF EXISTS (SELECT 1 FROM se2230_mcq_normalization.round_trip
               WHERE flat_rows <> 120 OR rebuilt_rows <> 120 OR flat_minus_rebuilt <> 0 OR rebuilt_minus_flat <> 0) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Normalization round trip failed.';
    END IF;
    COMMIT;
    SET SESSION sql_safe_updates = v_safe_updates;
END//
DELIMITER ;

CALL load_phase2_sample();


-- Demo test for the Phase 4 application: published, open until 28 February 2027
INSERT INTO test (test_id, course_id, title, duration_minutes, start_date, end_date)
VALUES (201, 1, 'DB201 demo quiz', 15, '2026-12-14 09:00:00', '2027-02-28 23:59:00');
INSERT INTO test_question (test_id, question_id, points, `position`) VALUES
    (201, 1, 3.00, 1),
    (201, 2, 3.00, 2),
    (201, 3, 4.00, 3);
UPDATE test SET status = 'published' WHERE test_id = 201;

-- 7. Verification queries
SELECT table_name, row_count FROM se2230_mcq.v_table_counts ORDER BY table_name;

SELECT COUNT(*) AS final_tables, SUM(row_count >= 20) AS tables_at_least_20,
       SUM(row_count >= 200) AS tables_at_least_200 FROM se2230_mcq.v_table_counts;

SELECT * FROM se2230_mcq_normalization.round_trip;

SELECT rule_name, violations FROM se2230_mcq.v_phase2_audit ORDER BY rule_name;

SELECT a.attempt_id, a.status, a.start_time, a.submit_time, w.deadline,
       s.score, s.total_points
FROM se2230_mcq.attempt AS a
JOIN se2230_mcq.v_attempt_window AS w ON w.attempt_id = a.attempt_id
JOIN se2230_mcq.v_attempt_score AS s ON s.attempt_id = a.attempt_id
WHERE a.attempt_id IN (1, 2, 7, 10, 13)
ORDER BY a.attempt_id;

SELECT * FROM se2230_mcq_normalization.enrollment_flat ORDER BY student_id, course_id LIMIT 20;
