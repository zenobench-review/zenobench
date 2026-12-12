(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 3)
         (= (citythreat city2) 4)
         (= (citythreat city3) 3)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 33)
         (route city0 city1)
         (= (timeTerre city1 city0) 33)
         (route city1 city0)
         (= (timeTerre city4 city1) 33)
         (route city4 city1)
         (= (timeTerre city1 city4) 33)
         (route city1 city4)
         (= (timeTerre city1 city2) 40)
         (route city1 city2)
         (= (timeTerre city1 city3) 39)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 13)
         (route city0 city2)
         (= (timeTerre city2 city0) 13)
         (route city2 city0)
         (= (timeTerre city4 city2) 13)
         (route city4 city2)
         (= (timeTerre city2 city4) 13)
         (route city2 city4)
         (= (timeTerre city2 city1) 40)
         (route city2 city1)
         (= (timeTerre city2 city3) 1)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 13)
         (route city0 city3)
         (= (timeTerre city3 city0) 13)
         (route city3 city0)
         (= (timeTerre city4 city3) 13)
         (route city4 city3)
         (= (timeTerre city3 city4) 13)
         (route city3 city4)
         (= (timeTerre city3 city1) 39)
         (route city3 city1)
         (= (timeTerre city3 city2) 1)
         (route city3 city2)
         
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
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         (at person10 city0)
         (at person11 city0)
         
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
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 33 13 13 
; Costs : 
; 3 4 3 
; Central flights : 
; 0 40 39 
; 40 0 1 
; 39 1 0 