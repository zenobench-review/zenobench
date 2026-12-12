(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 5)
         (= (citythreat city2) 5)
         (= (citythreat city3) 5)
         (= (citythreat city4) 7)
         (= (citythreat city5) 10)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 35)
         (route city0 city1)
         (= (timeTerre city1 city0) 35)
         (route city1 city0)
         (= (timeTerre city6 city1) 15)
         (route city6 city1)
         (= (timeTerre city1 city6) 15)
         (route city1 city6)
         (= (timeTerre city1 city2) 12)
         (route city1 city2)
         (= (timeTerre city1 city3) 4)
         (route city1 city3)
         (= (timeTerre city1 city4) 9)
         (route city1 city4)
         (= (timeTerre city1 city5) 7)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 35)
         (route city0 city2)
         (= (timeTerre city2 city0) 35)
         (route city2 city0)
         (= (timeTerre city6 city2) 15)
         (route city6 city2)
         (= (timeTerre city2 city6) 15)
         (route city2 city6)
         (= (timeTerre city2 city1) 12)
         (route city2 city1)
         (= (timeTerre city2 city3) 11)
         (route city2 city3)
         (= (timeTerre city2 city4) 3)
         (route city2 city4)
         (= (timeTerre city2 city5) 5)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 38)
         (route city0 city3)
         (= (timeTerre city3 city0) 38)
         (route city3 city0)
         (= (timeTerre city6 city3) 18)
         (route city6 city3)
         (= (timeTerre city3 city6) 18)
         (route city3 city6)
         (= (timeTerre city3 city1) 4)
         (route city3 city1)
         (= (timeTerre city3 city2) 11)
         (route city3 city2)
         (= (timeTerre city3 city4) 8)
         (route city3 city4)
         (= (timeTerre city3 city5) 6)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 35)
         (route city0 city4)
         (= (timeTerre city4 city0) 35)
         (route city4 city0)
         (= (timeTerre city6 city4) 15)
         (route city6 city4)
         (= (timeTerre city4 city6) 15)
         (route city4 city6)
         (= (timeTerre city4 city1) 9)
         (route city4 city1)
         (= (timeTerre city4 city2) 3)
         (route city4 city2)
         (= (timeTerre city4 city3) 8)
         (route city4 city3)
         (= (timeTerre city4 city5) 2)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 35)
         (route city0 city5)
         (= (timeTerre city5 city0) 35)
         (route city5 city0)
         (= (timeTerre city6 city5) 15)
         (route city6 city5)
         (= (timeTerre city5 city6) 15)
         (route city5 city6)
         (= (timeTerre city5 city1) 7)
         (route city5 city1)
         (= (timeTerre city5 city2) 5)
         (route city5 city2)
         (= (timeTerre city5 city3) 6)
         (route city5 city3)
         (= (timeTerre city5 city4) 2)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 35 35 38 35 35 
; Durations (C_G side) : 
; 15 15 18 15 15 
; Costs : 
; 5 5 5 7 10 
; Central flights : 
; 0 12 4 9 7 
; 12 0 11 3 5 
; 4 11 0 8 6 
; 9 3 8 0 2 
; 7 5 6 2 0 