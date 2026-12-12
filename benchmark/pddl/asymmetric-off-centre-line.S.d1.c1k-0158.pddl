(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 person5 person6 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 609)
         (= (citythreat city2) 493)
         (= (citythreat city3) 856)
         (= (citythreat city4) 920)
         (= (citythreat city5) 483)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 21)
         (route city0 city1)
         (= (timeTerre city1 city0) 21)
         (route city1 city0)
         (= (timeTerre city6 city1) 28)
         (route city6 city1)
         (= (timeTerre city1 city6) 28)
         (route city1 city6)
         (= (timeTerre city1 city2) 27)
         (route city1 city2)
         (= (timeTerre city1 city3) 48)
         (route city1 city3)
         (= (timeTerre city1 city4) 13)
         (route city1 city4)
         (= (timeTerre city1 city5) 8)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 13)
         (route city0 city2)
         (= (timeTerre city2 city0) 13)
         (route city2 city0)
         (= (timeTerre city6 city2) 22)
         (route city6 city2)
         (= (timeTerre city2 city6) 22)
         (route city2 city6)
         (= (timeTerre city2 city1) 27)
         (route city2 city1)
         (= (timeTerre city2 city3) 21)
         (route city2 city3)
         (= (timeTerre city2 city4) 14)
         (route city2 city4)
         (= (timeTerre city2 city5) 35)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 31)
         (route city0 city3)
         (= (timeTerre city3 city0) 31)
         (route city3 city0)
         (= (timeTerre city6 city3) 35)
         (route city6 city3)
         (= (timeTerre city3 city6) 35)
         (route city3 city6)
         (= (timeTerre city3 city1) 48)
         (route city3 city1)
         (= (timeTerre city3 city2) 21)
         (route city3 city2)
         (= (timeTerre city3 city4) 35)
         (route city3 city4)
         (= (timeTerre city3 city5) 56)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 12)
         (route city0 city4)
         (= (timeTerre city4 city0) 12)
         (route city4 city0)
         (= (timeTerre city6 city4) 21)
         (route city6 city4)
         (= (timeTerre city4 city6) 21)
         (route city4 city6)
         (= (timeTerre city4 city1) 13)
         (route city4 city1)
         (= (timeTerre city4 city2) 14)
         (route city4 city2)
         (= (timeTerre city4 city3) 35)
         (route city4 city3)
         (= (timeTerre city4 city5) 21)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 29)
         (route city0 city5)
         (= (timeTerre city5 city0) 29)
         (route city5 city0)
         (= (timeTerre city6 city5) 34)
         (route city6 city5)
         (= (timeTerre city5 city6) 34)
         (route city5 city6)
         (= (timeTerre city5 city1) 8)
         (route city5 city1)
         (= (timeTerre city5 city2) 35)
         (route city5 city2)
         (= (timeTerre city5 city3) 56)
         (route city5 city3)
         (= (timeTerre city5 city4) 21)
         (route city5 city4)
         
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
         (at plane2 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 21 13 31 12 29 
; Durations (C_G side) : 
; 28 22 35 21 34 
; Costs : 
; 609 493 856 920 483 
; Central flights : 
; 0 27 48 13 8 
; 27 0 21 14 35 
; 48 21 0 35 56 
; 13 14 35 0 21 
; 8 35 56 21 0 