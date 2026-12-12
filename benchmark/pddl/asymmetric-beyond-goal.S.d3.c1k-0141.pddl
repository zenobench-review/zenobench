(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 660)
         (= (citythreat city2) 633)
         (= (citythreat city3) 613)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 3869)
         (route city0 city1)
         (= (timeTerre city1 city0) 3869)
         (route city1 city0)
         (= (timeTerre city4 city1) 1931)
         (route city4 city1)
         (= (timeTerre city1 city4) 1931)
         (route city1 city4)
         (= (timeTerre city1 city2) 833)
         (route city1 city2)
         (= (timeTerre city1 city3) 803)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 3179)
         (route city0 city2)
         (= (timeTerre city2 city0) 3179)
         (route city2 city0)
         (= (timeTerre city4 city2) 1183)
         (route city4 city2)
         (= (timeTerre city2 city4) 1183)
         (route city2 city4)
         (= (timeTerre city2 city1) 833)
         (route city2 city1)
         (= (timeTerre city2 city3) 95)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 3261)
         (route city0 city3)
         (= (timeTerre city3 city0) 3261)
         (route city3 city0)
         (= (timeTerre city4 city3) 1263)
         (route city4 city3)
         (= (timeTerre city3 city4) 1263)
         (route city3 city4)
         (= (timeTerre city3 city1) 803)
         (route city3 city1)
         (= (timeTerre city3 city2) 95)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 3869 3179 3261 
; Durations (C_G side) : 
; 1931 1183 1263 
; Costs : 
; 660 633 613 
; Central flights : 
; 0 833 803 
; 833 0 95 
; 803 95 0 