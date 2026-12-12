(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 1)
         (= (citythreat city2) 0)
         (= (citythreat city3) 10)
         (= (citythreat city4) 2)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 38)
         (route city0 city1)
         (= (timeTerre city1 city0) 38)
         (route city1 city0)
         (= (timeTerre city5 city1) 18)
         (route city5 city1)
         (= (timeTerre city1 city5) 18)
         (route city1 city5)
         (= (timeTerre city1 city2) 5)
         (route city1 city2)
         (= (timeTerre city1 city3) 6)
         (route city1 city3)
         (= (timeTerre city1 city4) 7)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 34)
         (route city0 city2)
         (= (timeTerre city2 city0) 34)
         (route city2 city0)
         (= (timeTerre city5 city2) 14)
         (route city5 city2)
         (= (timeTerre city2 city5) 14)
         (route city2 city5)
         (= (timeTerre city2 city1) 5)
         (route city2 city1)
         (= (timeTerre city2 city3) 1)
         (route city2 city3)
         (= (timeTerre city2 city4) 3)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 34)
         (route city0 city3)
         (= (timeTerre city3 city0) 34)
         (route city3 city0)
         (= (timeTerre city5 city3) 14)
         (route city5 city3)
         (= (timeTerre city3 city5) 14)
         (route city3 city5)
         (= (timeTerre city3 city1) 6)
         (route city3 city1)
         (= (timeTerre city3 city2) 1)
         (route city3 city2)
         (= (timeTerre city3 city4) 4)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 31)
         (route city0 city4)
         (= (timeTerre city4 city0) 31)
         (route city4 city0)
         (= (timeTerre city5 city4) 11)
         (route city5 city4)
         (= (timeTerre city4 city5) 11)
         (route city4 city5)
         (= (timeTerre city4 city1) 7)
         (route city4 city1)
         (= (timeTerre city4 city2) 3)
         (route city4 city2)
         (= (timeTerre city4 city3) 4)
         (route city4 city3)
         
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
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at person8 city5)
         (at person9 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         (at plane4 city5)
         (at plane5 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 38 34 34 31 
; Durations (C_G side) : 
; 18 14 14 11 
; Costs : 
; 1 0 10 2 
; Central flights : 
; 0 5 6 7 
; 5 0 1 3 
; 6 1 0 4 
; 7 3 4 0 