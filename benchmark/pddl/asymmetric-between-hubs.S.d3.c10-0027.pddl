(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 10)
         (= (citythreat city3) 6)
         (= (citythreat city4) 0)
         (= (citythreat city5) 5)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1957)
         (route city0 city1)
         (= (timeTerre city1 city0) 1957)
         (route city1 city0)
         (= (timeTerre city6 city1) 1400)
         (route city6 city1)
         (= (timeTerre city1 city6) 1400)
         (route city1 city6)
         (= (timeTerre city1 city2) 609)
         (route city1 city2)
         (= (timeTerre city1 city3) 1604)
         (route city1 city3)
         (= (timeTerre city1 city4) 1771)
         (route city1 city4)
         (= (timeTerre city1 city5) 1565)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 1675)
         (route city0 city2)
         (= (timeTerre city2 city0) 1675)
         (route city2 city0)
         (= (timeTerre city6 city2) 1340)
         (route city6 city2)
         (= (timeTerre city2 city6) 1340)
         (route city2 city6)
         (= (timeTerre city2 city1) 609)
         (route city2 city1)
         (= (timeTerre city2 city3) 997)
         (route city2 city3)
         (= (timeTerre city2 city4) 1164)
         (route city2 city4)
         (= (timeTerre city2 city5) 991)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 1750)
         (route city0 city3)
         (= (timeTerre city3 city0) 1750)
         (route city3 city0)
         (= (timeTerre city6 city3) 1689)
         (route city6 city3)
         (= (timeTerre city3 city6) 1689)
         (route city3 city6)
         (= (timeTerre city3 city1) 1604)
         (route city3 city1)
         (= (timeTerre city3 city2) 997)
         (route city3 city2)
         (= (timeTerre city3 city4) 280)
         (route city3 city4)
         (= (timeTerre city3 city5) 324)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1590)
         (route city0 city4)
         (= (timeTerre city4 city0) 1590)
         (route city4 city0)
         (= (timeTerre city6 city4) 1967)
         (route city6 city4)
         (= (timeTerre city4 city6) 1967)
         (route city4 city6)
         (= (timeTerre city4 city1) 1771)
         (route city4 city1)
         (= (timeTerre city4 city2) 1164)
         (route city4 city2)
         (= (timeTerre city4 city3) 280)
         (route city4 city3)
         (= (timeTerre city4 city5) 595)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 2033)
         (route city0 city5)
         (= (timeTerre city5 city0) 2033)
         (route city5 city0)
         (= (timeTerre city6 city5) 1407)
         (route city6 city5)
         (= (timeTerre city5 city6) 1407)
         (route city5 city6)
         (= (timeTerre city5 city1) 1565)
         (route city5 city1)
         (= (timeTerre city5 city2) 991)
         (route city5 city2)
         (= (timeTerre city5 city3) 324)
         (route city5 city3)
         (= (timeTerre city5 city4) 595)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1957 1675 1750 1590 2033 
; Durations (C_G side) : 
; 1400 1340 1689 1967 1407 
; Costs : 
; 7 10 6 0 5 
; Central flights : 
; 0 609 1604 1771 1565 
; 609 0 997 1164 991 
; 1604 997 0 280 324 
; 1771 1164 280 0 595 
; 1565 991 324 595 0 