(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 78)
         (= (citythreat city2) 88)
         (= (citythreat city3) 359)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 145)
         (route city0 city1)
         (= (timeTerre city1 city0) 145)
         (route city1 city0)
         (= (timeTerre city4 city1) 226)
         (route city4 city1)
         (= (timeTerre city1 city4) 226)
         (route city1 city4)
         (= (timeTerre city1 city2) 154)
         (route city1 city2)
         (= (timeTerre city1 city3) 99)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 111)
         (route city0 city2)
         (= (timeTerre city2 city0) 111)
         (route city2 city0)
         (= (timeTerre city4 city2) 206)
         (route city4 city2)
         (= (timeTerre city2 city4) 206)
         (route city2 city4)
         (= (timeTerre city2 city1) 154)
         (route city2 city1)
         (= (timeTerre city2 city3) 55)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 100)
         (route city0 city3)
         (= (timeTerre city3 city0) 100)
         (route city3 city0)
         (= (timeTerre city4 city3) 200)
         (route city4 city3)
         (= (timeTerre city3 city4) 200)
         (route city3 city4)
         (= (timeTerre city3 city1) 99)
         (route city3 city1)
         (= (timeTerre city3 city2) 55)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at person6 city4)
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 145 111 100 
; Durations (C_G side) : 
; 226 206 200 
; Costs : 
; 78 88 359 
; Central flights : 
; 0 154 99 
; 154 0 55 
; 99 55 0 