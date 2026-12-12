(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 905)
         (= (citythreat city2) 687)
         (= (citythreat city3) 644)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 314)
         (route city0 city1)
         (= (timeTerre city1 city0) 314)
         (route city1 city0)
         (= (timeTerre city4 city1) 120)
         (route city4 city1)
         (= (timeTerre city1 city4) 120)
         (route city1 city4)
         (= (timeTerre city1 city2) 37)
         (route city1 city2)
         (= (timeTerre city1 city3) 100)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 321)
         (route city0 city2)
         (= (timeTerre city2 city0) 321)
         (route city2 city0)
         (= (timeTerre city4 city2) 121)
         (route city4 city2)
         (= (timeTerre city2 city4) 121)
         (route city2 city4)
         (= (timeTerre city2 city1) 37)
         (route city2 city1)
         (= (timeTerre city2 city3) 69)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 380)
         (route city0 city3)
         (= (timeTerre city3 city0) 380)
         (route city3 city0)
         (= (timeTerre city4 city3) 181)
         (route city4 city3)
         (= (timeTerre city3 city4) 181)
         (route city3 city4)
         (= (timeTerre city3 city1) 100)
         (route city3 city1)
         (= (timeTerre city3 city2) 69)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 314 321 380 
; Durations (C_G side) : 
; 120 121 181 
; Costs : 
; 905 687 644 
; Central flights : 
; 0 37 100 
; 37 0 69 
; 100 69 0 