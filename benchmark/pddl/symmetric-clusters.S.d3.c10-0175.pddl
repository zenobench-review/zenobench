(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 3)
         (= (citythreat city2) 6)
         (= (citythreat city3) 4)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 3258)
         (route city0 city1)
         (= (timeTerre city1 city0) 3258)
         (route city1 city0)
         (= (timeTerre city4 city1) 3258)
         (route city4 city1)
         (= (timeTerre city1 city4) 3258)
         (route city1 city4)
         (= (timeTerre city1 city2) 945)
         (route city1 city2)
         (= (timeTerre city1 city3) 886)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 2377)
         (route city0 city2)
         (= (timeTerre city2 city0) 2377)
         (route city2 city0)
         (= (timeTerre city4 city2) 2377)
         (route city4 city2)
         (= (timeTerre city2 city4) 2377)
         (route city2 city4)
         (= (timeTerre city2 city1) 945)
         (route city2 city1)
         (= (timeTerre city2 city3) 59)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 2430)
         (route city0 city3)
         (= (timeTerre city3 city0) 2430)
         (route city3 city0)
         (= (timeTerre city4 city3) 2430)
         (route city4 city3)
         (= (timeTerre city3 city4) 2430)
         (route city3 city4)
         (= (timeTerre city3 city1) 886)
         (route city3 city1)
         (= (timeTerre city3 city2) 59)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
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
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 3258 2377 2430 
; Costs : 
; 3 6 4 
; Central flights : 
; 0 945 886 
; 945 0 59 
; 886 59 0 