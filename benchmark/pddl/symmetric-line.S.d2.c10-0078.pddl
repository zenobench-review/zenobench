(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 1)
         (= (citythreat city3) 6)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 159)
         (route city0 city1)
         (= (timeTerre city1 city0) 159)
         (route city1 city0)
         (= (timeTerre city4 city1) 159)
         (route city4 city1)
         (= (timeTerre city1 city4) 159)
         (route city1 city4)
         (= (timeTerre city1 city2) 18)
         (route city1 city2)
         (= (timeTerre city1 city3) 78)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 145)
         (route city0 city2)
         (= (timeTerre city2 city0) 145)
         (route city2 city0)
         (= (timeTerre city4 city2) 145)
         (route city4 city2)
         (= (timeTerre city2 city4) 145)
         (route city2 city4)
         (= (timeTerre city2 city1) 18)
         (route city2 city1)
         (= (timeTerre city2 city3) 60)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 110)
         (route city0 city3)
         (= (timeTerre city3 city0) 110)
         (route city3 city0)
         (= (timeTerre city4 city3) 110)
         (route city4 city3)
         (= (timeTerre city3 city4) 110)
         (route city3 city4)
         (= (timeTerre city3 city1) 78)
         (route city3 city1)
         (= (timeTerre city3 city2) 60)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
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
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 159 145 110 
; Costs : 
; 7 1 6 
; Central flights : 
; 0 18 78 
; 18 0 60 
; 78 60 0 