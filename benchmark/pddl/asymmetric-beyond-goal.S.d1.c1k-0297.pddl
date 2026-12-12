(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 290)
         (= (citythreat city2) 367)
         (= (citythreat city3) 764)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 39)
         (route city0 city1)
         (= (timeTerre city1 city0) 39)
         (route city1 city0)
         (= (timeTerre city4 city1) 20)
         (route city4 city1)
         (= (timeTerre city1 city4) 20)
         (route city1 city4)
         (= (timeTerre city1 city2) 6)
         (route city1 city2)
         (= (timeTerre city1 city3) 8)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 33)
         (route city0 city2)
         (= (timeTerre city2 city0) 33)
         (route city2 city0)
         (= (timeTerre city4 city2) 14)
         (route city4 city2)
         (= (timeTerre city2 city4) 14)
         (route city2 city4)
         (= (timeTerre city2 city1) 6)
         (route city2 city1)
         (= (timeTerre city2 city3) 6)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 33)
         (route city0 city3)
         (= (timeTerre city3 city0) 33)
         (route city3 city0)
         (= (timeTerre city4 city3) 13)
         (route city4 city3)
         (= (timeTerre city3 city4) 13)
         (route city3 city4)
         (= (timeTerre city3 city1) 8)
         (route city3 city1)
         (= (timeTerre city3 city2) 6)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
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
         (at plane2 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 39 33 33 
; Durations (C_G side) : 
; 20 14 13 
; Costs : 
; 290 367 764 
; Central flights : 
; 0 6 8 
; 6 0 6 
; 8 6 0 