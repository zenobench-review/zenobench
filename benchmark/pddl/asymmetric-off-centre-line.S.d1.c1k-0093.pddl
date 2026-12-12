(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 255)
         (= (citythreat city2) 985)
         (= (citythreat city3) 942)
         (= (citythreat city4) 894)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 33)
         (route city0 city1)
         (= (timeTerre city1 city0) 33)
         (route city1 city0)
         (= (timeTerre city5 city1) 37)
         (route city5 city1)
         (= (timeTerre city1 city5) 37)
         (route city1 city5)
         (= (timeTerre city1 city2) 20)
         (route city1 city2)
         (= (timeTerre city1 city3) 19)
         (route city1 city3)
         (= (timeTerre city1 city4) 44)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 15)
         (route city0 city2)
         (= (timeTerre city2 city0) 15)
         (route city2 city0)
         (= (timeTerre city5 city2) 23)
         (route city5 city2)
         (= (timeTerre city2 city5) 23)
         (route city2 city5)
         (= (timeTerre city2 city1) 20)
         (route city2 city1)
         (= (timeTerre city2 city3) 1)
         (route city2 city3)
         (= (timeTerre city2 city4) 24)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 16)
         (route city0 city3)
         (= (timeTerre city3 city0) 16)
         (route city3 city0)
         (= (timeTerre city5 city3) 23)
         (route city5 city3)
         (= (timeTerre city3 city5) 23)
         (route city3 city5)
         (= (timeTerre city3 city1) 19)
         (route city3 city1)
         (= (timeTerre city3 city2) 1)
         (route city3 city2)
         (= (timeTerre city3 city4) 25)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 16)
         (route city0 city4)
         (= (timeTerre city4 city0) 16)
         (route city4 city0)
         (= (timeTerre city5 city4) 24)
         (route city5 city4)
         (= (timeTerre city4 city5) 24)
         (route city4 city5)
         (= (timeTerre city4 city1) 44)
         (route city4 city1)
         (= (timeTerre city4 city2) 24)
         (route city4 city2)
         (= (timeTerre city4 city3) 25)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at plane1 city5)
         (at plane2 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 33 15 16 16 
; Durations (C_G side) : 
; 37 23 23 24 
; Costs : 
; 255 985 942 894 
; Central flights : 
; 0 20 19 44 
; 20 0 1 24 
; 19 1 0 25 
; 44 24 25 0 