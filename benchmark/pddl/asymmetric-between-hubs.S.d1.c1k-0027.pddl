(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 283)
         (= (citythreat city2) 879)
         (= (citythreat city3) 213)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 23)
         (route city0 city1)
         (= (timeTerre city1 city0) 23)
         (route city1 city0)
         (= (timeTerre city4 city1) 11)
         (route city4 city1)
         (= (timeTerre city1 city4) 11)
         (route city1 city4)
         (= (timeTerre city1 city2) 14)
         (route city1 city2)
         (= (timeTerre city1 city3) 7)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 10)
         (route city0 city2)
         (= (timeTerre city2 city0) 10)
         (route city2 city0)
         (= (timeTerre city4 city2) 20)
         (route city4 city2)
         (= (timeTerre city2 city4) 20)
         (route city2 city4)
         (= (timeTerre city2 city1) 14)
         (route city2 city1)
         (= (timeTerre city2 city3) 9)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 17)
         (route city0 city3)
         (= (timeTerre city3 city0) 17)
         (route city3 city0)
         (= (timeTerre city4 city3) 17)
         (route city4 city3)
         (= (timeTerre city3 city4) 17)
         (route city3 city4)
         (= (timeTerre city3 city1) 7)
         (route city3 city1)
         (= (timeTerre city3 city2) 9)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 23 10 17 
; Durations (C_G side) : 
; 11 20 17 
; Costs : 
; 283 879 213 
; Central flights : 
; 0 14 7 
; 14 0 9 
; 7 9 0 