(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 70)
         (= (citythreat city2) 59)
         (= (citythreat city3) 43)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 12)
         (route city0 city1)
         (= (timeTerre city1 city0) 12)
         (route city1 city0)
         (= (timeTerre city4 city1) 12)
         (route city4 city1)
         (= (timeTerre city1 city4) 12)
         (route city1 city4)
         (= (timeTerre city1 city2) 13)
         (route city1 city2)
         (= (timeTerre city1 city3) 23)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 22)
         (route city0 city2)
         (= (timeTerre city2 city0) 22)
         (route city2 city0)
         (= (timeTerre city4 city2) 22)
         (route city4 city2)
         (= (timeTerre city2 city4) 22)
         (route city2 city4)
         (= (timeTerre city2 city1) 13)
         (route city2 city1)
         (= (timeTerre city2 city3) 10)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 32)
         (route city0 city3)
         (= (timeTerre city3 city0) 32)
         (route city3 city0)
         (= (timeTerre city4 city3) 32)
         (route city4 city3)
         (= (timeTerre city3 city4) 32)
         (route city3 city4)
         (= (timeTerre city3 city1) 23)
         (route city3 city1)
         (= (timeTerre city3 city2) 10)
         (route city3 city2)
         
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
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 12 22 32 
; Costs : 
; 70 59 43 
; Central flights : 
; 0 13 23 
; 13 0 10 
; 23 10 0 