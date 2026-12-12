(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 10)
         (= (citythreat city2) 5)
         (= (citythreat city3) 0)
         (= (citythreat city4) 0)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 1109)
         (route city0 city1)
         (= (timeTerre city1 city0) 1109)
         (route city1 city0)
         (= (timeTerre city5 city1) 1946)
         (route city5 city1)
         (= (timeTerre city1 city5) 1946)
         (route city1 city5)
         (= (timeTerre city1 city2) 456)
         (route city1 city2)
         (= (timeTerre city1 city3) 1220)
         (route city1 city3)
         (= (timeTerre city1 city4) 1073)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 1467)
         (route city0 city2)
         (= (timeTerre city2 city0) 1467)
         (route city2 city0)
         (= (timeTerre city5 city2) 1824)
         (route city5 city2)
         (= (timeTerre city2 city5) 1824)
         (route city2 city5)
         (= (timeTerre city2 city1) 456)
         (route city2 city1)
         (= (timeTerre city2 city3) 1496)
         (route city2 city3)
         (= (timeTerre city2 city4) 654)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 1861)
         (route city0 city3)
         (= (timeTerre city3 city0) 1861)
         (route city3 city0)
         (= (timeTerre city5 city3) 1518)
         (route city5 city3)
         (= (timeTerre city3 city5) 1518)
         (route city3 city5)
         (= (timeTerre city3 city1) 1220)
         (route city3 city1)
         (= (timeTerre city3 city2) 1496)
         (route city3 city2)
         (= (timeTerre city3 city4) 1778)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 2120)
         (route city0 city4)
         (= (timeTerre city4 city0) 2120)
         (route city4 city0)
         (= (timeTerre city5 city4) 1505)
         (route city5 city4)
         (= (timeTerre city4 city5) 1505)
         (route city4 city5)
         (= (timeTerre city4 city1) 1073)
         (route city4 city1)
         (= (timeTerre city4 city2) 654)
         (route city4 city2)
         (= (timeTerre city4 city3) 1778)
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
; 1109 1467 1861 2120 
; Durations (C_G side) : 
; 1946 1824 1518 1505 
; Costs : 
; 10 5 0 0 
; Central flights : 
; 0 456 1220 1073 
; 456 0 1496 654 
; 1220 1496 0 1778 
; 1073 654 1778 0 