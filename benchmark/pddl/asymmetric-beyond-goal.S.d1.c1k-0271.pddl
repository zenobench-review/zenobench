(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 191)
         (= (citythreat city2) 749)
         (= (citythreat city3) 667)
         (= (citythreat city4) 299)
         (= (citythreat city5) 198)
         (= (citythreat city6) 303)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 30)
         (route city0 city1)
         (= (timeTerre city1 city0) 30)
         (route city1 city0)
         (= (timeTerre city7 city1) 11)
         (route city7 city1)
         (= (timeTerre city1 city7) 11)
         (route city1 city7)
         (= (timeTerre city1 city2) 14)
         (route city1 city2)
         (= (timeTerre city1 city3) 2)
         (route city1 city3)
         (= (timeTerre city1 city4) 6)
         (route city1 city4)
         (= (timeTerre city1 city5) 6)
         (route city1 city5)
         (= (timeTerre city1 city6) 4)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 38)
         (route city0 city2)
         (= (timeTerre city2 city0) 38)
         (route city2 city0)
         (= (timeTerre city7 city2) 19)
         (route city7 city2)
         (= (timeTerre city2 city7) 19)
         (route city2 city7)
         (= (timeTerre city2 city1) 14)
         (route city2 city1)
         (= (timeTerre city2 city3) 14)
         (route city2 city3)
         (= (timeTerre city2 city4) 13)
         (route city2 city4)
         (= (timeTerre city2 city5) 9)
         (route city2 city5)
         (= (timeTerre city2 city6) 10)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 32)
         (route city0 city3)
         (= (timeTerre city3 city0) 32)
         (route city3 city0)
         (= (timeTerre city7 city3) 13)
         (route city7 city3)
         (= (timeTerre city3 city7) 13)
         (route city3 city7)
         (= (timeTerre city3 city1) 2)
         (route city3 city1)
         (= (timeTerre city3 city2) 14)
         (route city3 city2)
         (= (timeTerre city3 city4) 4)
         (route city3 city4)
         (= (timeTerre city3 city5) 7)
         (route city3 city5)
         (= (timeTerre city3 city6) 5)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 36)
         (route city0 city4)
         (= (timeTerre city4 city0) 36)
         (route city4 city0)
         (= (timeTerre city7 city4) 17)
         (route city7 city4)
         (= (timeTerre city4 city7) 17)
         (route city4 city7)
         (= (timeTerre city4 city1) 6)
         (route city4 city1)
         (= (timeTerre city4 city2) 13)
         (route city4 city2)
         (= (timeTerre city4 city3) 4)
         (route city4 city3)
         (= (timeTerre city4 city5) 9)
         (route city4 city5)
         (= (timeTerre city4 city6) 7)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 30)
         (route city0 city5)
         (= (timeTerre city5 city0) 30)
         (route city5 city0)
         (= (timeTerre city7 city5) 10)
         (route city7 city5)
         (= (timeTerre city5 city7) 10)
         (route city5 city7)
         (= (timeTerre city5 city1) 6)
         (route city5 city1)
         (= (timeTerre city5 city2) 9)
         (route city5 city2)
         (= (timeTerre city5 city3) 7)
         (route city5 city3)
         (= (timeTerre city5 city4) 9)
         (route city5 city4)
         (= (timeTerre city5 city6) 2)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 31)
         (route city0 city6)
         (= (timeTerre city6 city0) 31)
         (route city6 city0)
         (= (timeTerre city7 city6) 11)
         (route city7 city6)
         (= (timeTerre city6 city7) 11)
         (route city6 city7)
         (= (timeTerre city6 city1) 4)
         (route city6 city1)
         (= (timeTerre city6 city2) 10)
         (route city6 city2)
         (= (timeTerre city6 city3) 5)
         (route city6 city3)
         (= (timeTerre city6 city4) 7)
         (route city6 city4)
         (= (timeTerre city6 city5) 2)
         (route city6 city5)
         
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
         (at person1 city7)
         (at person2 city7)
         (at person3 city7)
         (at person4 city7)
         (at plane1 city7)
         (at plane2 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 30 38 32 36 30 31 
; Durations (C_G side) : 
; 11 19 13 17 10 11 
; Costs : 
; 191 749 667 299 198 303 
; Central flights : 
; 0 14 2 6 6 4 
; 14 0 14 13 9 10 
; 2 14 0 4 7 5 
; 6 13 4 0 9 7 
; 6 9 7 9 0 2 
; 4 10 5 7 2 0 