(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 2)
         (= (citythreat city2) 2)
         (= (citythreat city3) 3)
         (= (citythreat city4) 3)
         (= (citythreat city5) 1)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 24)
         (route city0 city1)
         (= (timeTerre city1 city0) 24)
         (route city1 city0)
         (= (timeTerre city6 city1) 12)
         (route city6 city1)
         (= (timeTerre city1 city6) 12)
         (route city1 city6)
         (= (timeTerre city1 city2) 24)
         (route city1 city2)
         (= (timeTerre city1 city3) 13)
         (route city1 city3)
         (= (timeTerre city1 city4) 13)
         (route city1 city4)
         (= (timeTerre city1 city5) 1)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 10)
         (route city0 city2)
         (= (timeTerre city2 city0) 10)
         (route city2 city0)
         (= (timeTerre city6 city2) 25)
         (route city6 city2)
         (= (timeTerre city2 city6) 25)
         (route city2 city6)
         (= (timeTerre city2 city1) 24)
         (route city2 city1)
         (= (timeTerre city2 city3) 11)
         (route city2 city3)
         (= (timeTerre city2 city4) 15)
         (route city2 city4)
         (= (timeTerre city2 city5) 24)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 13)
         (route city0 city3)
         (= (timeTerre city3 city0) 13)
         (route city3 city0)
         (= (timeTerre city6 city3) 17)
         (route city6 city3)
         (= (timeTerre city3 city6) 17)
         (route city3 city6)
         (= (timeTerre city3 city1) 13)
         (route city3 city1)
         (= (timeTerre city3 city2) 11)
         (route city3 city2)
         (= (timeTerre city3 city4) 7)
         (route city3 city4)
         (= (timeTerre city3 city5) 13)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 11)
         (route city0 city4)
         (= (timeTerre city4 city0) 11)
         (route city4 city0)
         (= (timeTerre city6 city4) 22)
         (route city6 city4)
         (= (timeTerre city4 city6) 22)
         (route city4 city6)
         (= (timeTerre city4 city1) 13)
         (route city4 city1)
         (= (timeTerre city4 city2) 15)
         (route city4 city2)
         (= (timeTerre city4 city3) 7)
         (route city4 city3)
         (= (timeTerre city4 city5) 14)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 25)
         (route city0 city5)
         (= (timeTerre city5 city0) 25)
         (route city5 city0)
         (= (timeTerre city6 city5) 11)
         (route city6 city5)
         (= (timeTerre city5 city6) 11)
         (route city5 city6)
         (= (timeTerre city5 city1) 1)
         (route city5 city1)
         (= (timeTerre city5 city2) 24)
         (route city5 city2)
         (= (timeTerre city5 city3) 13)
         (route city5 city3)
         (= (timeTerre city5 city4) 14)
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
; 24 10 13 11 25 
; Durations (C_G side) : 
; 12 25 17 22 11 
; Costs : 
; 2 2 3 3 1 
; Central flights : 
; 0 24 13 13 1 
; 24 0 11 15 24 
; 13 11 0 7 13 
; 13 15 7 0 14 
; 1 24 13 14 0 