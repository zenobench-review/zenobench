(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 6)
         (= (citythreat city2) 7)
         (= (citythreat city3) 8)
         (= (citythreat city4) 5)
         (= (citythreat city5) 1)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1709)
         (route city0 city1)
         (= (timeTerre city1 city0) 1709)
         (route city1 city0)
         (= (timeTerre city6 city1) 1709)
         (route city6 city1)
         (= (timeTerre city1 city6) 1709)
         (route city1 city6)
         (= (timeTerre city1 city2) 3086)
         (route city1 city2)
         (= (timeTerre city1 city3) 3358)
         (route city1 city3)
         (= (timeTerre city1 city4) 29)
         (route city1 city4)
         (= (timeTerre city1 city5) 141)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 1972)
         (route city0 city2)
         (= (timeTerre city2 city0) 1972)
         (route city2 city0)
         (= (timeTerre city6 city2) 1972)
         (route city6 city2)
         (= (timeTerre city2 city6) 1972)
         (route city2 city6)
         (= (timeTerre city2 city1) 3086)
         (route city2 city1)
         (= (timeTerre city2 city3) 272)
         (route city2 city3)
         (= (timeTerre city2 city4) 3057)
         (route city2 city4)
         (= (timeTerre city2 city5) 3227)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 2211)
         (route city0 city3)
         (= (timeTerre city3 city0) 2211)
         (route city3 city0)
         (= (timeTerre city6 city3) 2211)
         (route city6 city3)
         (= (timeTerre city3 city6) 2211)
         (route city3 city6)
         (= (timeTerre city3 city1) 3358)
         (route city3 city1)
         (= (timeTerre city3 city2) 272)
         (route city3 city2)
         (= (timeTerre city3 city4) 3329)
         (route city3 city4)
         (= (timeTerre city3 city5) 3499)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1686)
         (route city0 city4)
         (= (timeTerre city4 city0) 1686)
         (route city4 city0)
         (= (timeTerre city6 city4) 1686)
         (route city6 city4)
         (= (timeTerre city4 city6) 1686)
         (route city4 city6)
         (= (timeTerre city4 city1) 29)
         (route city4 city1)
         (= (timeTerre city4 city2) 3057)
         (route city4 city2)
         (= (timeTerre city4 city3) 3329)
         (route city4 city3)
         (= (timeTerre city4 city5) 170)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1825)
         (route city0 city5)
         (= (timeTerre city5 city0) 1825)
         (route city5 city0)
         (= (timeTerre city6 city5) 1825)
         (route city6 city5)
         (= (timeTerre city5 city6) 1825)
         (route city5 city6)
         (= (timeTerre city5 city1) 141)
         (route city5 city1)
         (= (timeTerre city5 city2) 3227)
         (route city5 city2)
         (= (timeTerre city5 city3) 3499)
         (route city5 city3)
         (= (timeTerre city5 city4) 170)
         (route city5 city4)
         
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
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 1709 1972 2211 1686 1825 
; Costs : 
; 6 7 8 5 1 
; Central flights : 
; 0 3086 3358 29 141 
; 3086 0 272 3057 3227 
; 3358 272 0 3329 3499 
; 29 3057 3329 0 170 
; 141 3227 3499 170 0 