(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 3)
         (= (citythreat city2) 6)
         (= (citythreat city3) 10)
         (= (citythreat city4) 0)
         (= (citythreat city5) 1)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 17)
         (route city0 city1)
         (= (timeTerre city1 city0) 17)
         (route city1 city0)
         (= (timeTerre city6 city1) 15)
         (route city6 city1)
         (= (timeTerre city1 city6) 15)
         (route city1 city6)
         (= (timeTerre city1 city2) 12)
         (route city1 city2)
         (= (timeTerre city1 city3) 10)
         (route city1 city3)
         (= (timeTerre city1 city4) 16)
         (route city1 city4)
         (= (timeTerre city1 city5) 16)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 15)
         (route city0 city2)
         (= (timeTerre city2 city0) 15)
         (route city2 city0)
         (= (timeTerre city6 city2) 18)
         (route city6 city2)
         (= (timeTerre city2 city6) 18)
         (route city2 city6)
         (= (timeTerre city2 city1) 12)
         (route city2 city1)
         (= (timeTerre city2 city3) 4)
         (route city2 city3)
         (= (timeTerre city2 city4) 5)
         (route city2 city4)
         (= (timeTerre city2 city5) 4)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 12)
         (route city0 city3)
         (= (timeTerre city3 city0) 12)
         (route city3 city0)
         (= (timeTerre city6 city3) 19)
         (route city6 city3)
         (= (timeTerre city3 city6) 19)
         (route city3 city6)
         (= (timeTerre city3 city1) 10)
         (route city3 city1)
         (= (timeTerre city3 city2) 4)
         (route city3 city2)
         (= (timeTerre city3 city4) 6)
         (route city3 city4)
         (= (timeTerre city3 city5) 8)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 12)
         (route city0 city4)
         (= (timeTerre city4 city0) 12)
         (route city4 city0)
         (= (timeTerre city6 city4) 23)
         (route city6 city4)
         (= (timeTerre city4 city6) 23)
         (route city4 city6)
         (= (timeTerre city4 city1) 16)
         (route city4 city1)
         (= (timeTerre city4 city2) 5)
         (route city4 city2)
         (= (timeTerre city4 city3) 6)
         (route city4 city3)
         (= (timeTerre city4 city5) 7)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 19)
         (route city0 city5)
         (= (timeTerre city5 city0) 19)
         (route city5 city0)
         (= (timeTerre city6 city5) 19)
         (route city6 city5)
         (= (timeTerre city5 city6) 19)
         (route city5 city6)
         (= (timeTerre city5 city1) 16)
         (route city5 city1)
         (= (timeTerre city5 city2) 4)
         (route city5 city2)
         (= (timeTerre city5 city3) 8)
         (route city5 city3)
         (= (timeTerre city5 city4) 7)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 17 15 12 12 19 
; Durations (C_G side) : 
; 15 18 19 23 19 
; Costs : 
; 3 6 10 0 1 
; Central flights : 
; 0 12 10 16 16 
; 12 0 4 5 4 
; 10 4 0 6 8 
; 16 5 6 0 7 
; 16 4 8 7 0 