(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 4)
         (= (citythreat city2) 9)
         (= (citythreat city3) 4)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 1014)
         (route city0 city1)
         (= (timeTerre city1 city0) 1014)
         (route city1 city0)
         (= (timeTerre city4 city1) 2007)
         (route city4 city1)
         (= (timeTerre city1 city4) 2007)
         (route city1 city4)
         (= (timeTerre city1 city2) 1870)
         (route city1 city2)
         (= (timeTerre city1 city3) 1855)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 1977)
         (route city0 city2)
         (= (timeTerre city2 city0) 1977)
         (route city2 city0)
         (= (timeTerre city4 city2) 2628)
         (route city4 city2)
         (= (timeTerre city2 city4) 2628)
         (route city2 city4)
         (= (timeTerre city2 city1) 1870)
         (route city2 city1)
         (= (timeTerre city2 city3) 15)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 1964)
         (route city0 city3)
         (= (timeTerre city3 city0) 1964)
         (route city3 city0)
         (= (timeTerre city4 city3) 2618)
         (route city4 city3)
         (= (timeTerre city3 city4) 2618)
         (route city3 city4)
         (= (timeTerre city3 city1) 1855)
         (route city3 city1)
         (= (timeTerre city3 city2) 15)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at person6 city4)
         (at person7 city4)
         (at person8 city4)
         (at person9 city4)
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         (at plane5 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1014 1977 1964 
; Durations (C_G side) : 
; 2007 2628 2618 
; Costs : 
; 4 9 4 
; Central flights : 
; 0 1870 1855 
; 1870 0 15 
; 1855 15 0 