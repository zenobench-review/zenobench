(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 person13 person14 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 9)
         (= (citythreat city2) 10)
         (= (citythreat city3) 2)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 182)
         (route city0 city1)
         (= (timeTerre city1 city0) 182)
         (route city1 city0)
         (= (timeTerre city4 city1) 152)
         (route city4 city1)
         (= (timeTerre city1 city4) 152)
         (route city1 city4)
         (= (timeTerre city1 city2) 53)
         (route city1 city2)
         (= (timeTerre city1 city3) 79)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 231)
         (route city0 city2)
         (= (timeTerre city2 city0) 231)
         (route city2 city0)
         (= (timeTerre city4 city2) 108)
         (route city4 city2)
         (= (timeTerre city2 city4) 108)
         (route city2 city4)
         (= (timeTerre city2 city1) 53)
         (route city2 city1)
         (= (timeTerre city2 city3) 79)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 191)
         (route city0 city3)
         (= (timeTerre city3 city0) 191)
         (route city3 city0)
         (= (timeTerre city4 city3) 109)
         (route city4 city3)
         (= (timeTerre city3 city4) 109)
         (route city3 city4)
         (= (timeTerre city3 city1) 79)
         (route city3 city1)
         (= (timeTerre city3 city2) 79)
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
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         (at plane5 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 182 231 191 
; Durations (C_G side) : 
; 152 108 109 
; Costs : 
; 9 10 2 
; Central flights : 
; 0 53 79 
; 53 0 79 
; 79 79 0 