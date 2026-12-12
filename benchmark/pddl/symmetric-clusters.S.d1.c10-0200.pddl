(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 5)
         (= (citythreat city2) 10)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 27)
         (route city0 city1)
         (= (timeTerre city1 city0) 27)
         (route city1 city0)
         (= (timeTerre city3 city1) 27)
         (route city3 city1)
         (= (timeTerre city1 city3) 27)
         (route city1 city3)
         (= (timeTerre city1 city2) 10)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 18)
         (route city0 city2)
         (= (timeTerre city2 city0) 18)
         (route city2 city0)
         (= (timeTerre city3 city2) 18)
         (route city3 city2)
         (= (timeTerre city2 city3) 18)
         (route city2 city3)
         (= (timeTerre city2 city1) 10)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         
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
         (at person1 city3)
         (at person2 city3)
         (at person3 city3)
         (at person4 city3)
         (at person5 city3)
         (at person6 city3)
         (at person7 city3)
         (at person8 city3)
         (at person9 city3)
         (at plane1 city3)
         (at plane2 city3)
         (at plane3 city3)
         (at plane4 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 27 18 
; Costs : 
; 5 10 
; Central flights : 
; 0 10 
; 10 0 