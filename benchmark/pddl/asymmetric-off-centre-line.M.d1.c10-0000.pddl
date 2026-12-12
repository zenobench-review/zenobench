(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 person13 person14 person15 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 4)
         (= (citythreat city2) 4)
         (= (citythreat city3) 7)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 12)
         (route city0 city1)
         (= (timeTerre city1 city0) 12)
         (route city1 city0)
         (= (timeTerre city4 city1) 21)
         (route city4 city1)
         (= (timeTerre city1 city4) 21)
         (route city1 city4)
         (= (timeTerre city1 city2) 31)
         (route city1 city2)
         (= (timeTerre city1 city3) 2)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 27)
         (route city0 city2)
         (= (timeTerre city2 city0) 27)
         (route city2 city0)
         (= (timeTerre city4 city2) 32)
         (route city4 city2)
         (= (timeTerre city2 city4) 32)
         (route city2 city4)
         (= (timeTerre city2 city1) 31)
         (route city2 city1)
         (= (timeTerre city2 city3) 29)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 11)
         (route city0 city3)
         (= (timeTerre city3 city0) 11)
         (route city3 city0)
         (= (timeTerre city4 city3) 20)
         (route city4 city3)
         (= (timeTerre city3 city4) 20)
         (route city3 city4)
         (= (timeTerre city3 city1) 2)
         (route city3 city1)
         (= (timeTerre city3 city2) 29)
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
         (at person10 city0)
         (at person11 city0)
         (at person12 city0)
         (at person13 city0)
         (at person14 city0)
         (at person15 city0)
         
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
         (at person10 city4)
         (at person11 city4)
         (at person12 city4)
         (at person13 city4)
         (at person14 city4)
         (at person15 city4)
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         (at plane5 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 12 27 11 
; Durations (C_G side) : 
; 21 32 20 
; Costs : 
; 4 4 7 
; Central flights : 
; 0 31 2 
; 31 0 29 
; 2 29 0 