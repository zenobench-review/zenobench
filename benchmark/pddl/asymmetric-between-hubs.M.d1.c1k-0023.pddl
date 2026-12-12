(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 plane6 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 269)
         (= (citythreat city2) 336)
         (= (citythreat city3) 240)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 23)
         (route city0 city1)
         (= (timeTerre city1 city0) 23)
         (route city1 city0)
         (= (timeTerre city4 city1) 11)
         (route city4 city1)
         (= (timeTerre city1 city4) 11)
         (route city1 city4)
         (= (timeTerre city1 city2) 5)
         (route city1 city2)
         (= (timeTerre city1 city3) 23)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 18)
         (route city0 city2)
         (= (timeTerre city2 city0) 18)
         (route city2 city0)
         (= (timeTerre city4 city2) 13)
         (route city4 city2)
         (= (timeTerre city2 city4) 13)
         (route city2 city4)
         (= (timeTerre city2 city1) 5)
         (route city2 city1)
         (= (timeTerre city2 city3) 18)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 12)
         (route city0 city3)
         (= (timeTerre city3 city0) 12)
         (route city3 city0)
         (= (timeTerre city4 city3) 25)
         (route city4 city3)
         (= (timeTerre city3 city4) 25)
         (route city3 city4)
         (= (timeTerre city3 city1) 23)
         (route city3 city1)
         (= (timeTerre city3 city2) 18)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (at plane6 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         (libre plane6)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         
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
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         (at plane5 city4)
         (at plane6 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 23 18 12 
; Durations (C_G side) : 
; 11 13 25 
; Costs : 
; 269 336 240 
; Central flights : 
; 0 5 23 
; 5 0 18 
; 23 18 0 