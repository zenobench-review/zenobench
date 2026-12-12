(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 person7 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 4)
         (= (citythreat city2) 4)
         (= (citythreat city3) 4)
         (= (citythreat city4) 6)
         (= (citythreat city5) 5)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 10)
         (route city0 city1)
         (= (timeTerre city1 city0) 10)
         (route city1 city0)
         (= (timeTerre city6 city1) 27)
         (route city6 city1)
         (= (timeTerre city1 city6) 27)
         (route city1 city6)
         (= (timeTerre city1 city2) 21)
         (route city1 city2)
         (= (timeTerre city1 city3) 4)
         (route city1 city3)
         (= (timeTerre city1 city4) 16)
         (route city1 city4)
         (= (timeTerre city1 city5) 13)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 17)
         (route city0 city2)
         (= (timeTerre city2 city0) 17)
         (route city2 city0)
         (= (timeTerre city6 city2) 19)
         (route city6 city2)
         (= (timeTerre city2 city6) 19)
         (route city2 city6)
         (= (timeTerre city2 city1) 21)
         (route city2 city1)
         (= (timeTerre city2 city3) 18)
         (route city2 city3)
         (= (timeTerre city2 city4) 7)
         (route city2 city4)
         (= (timeTerre city2 city5) 13)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 11)
         (route city0 city3)
         (= (timeTerre city3 city0) 11)
         (route city3 city0)
         (= (timeTerre city6 city3) 23)
         (route city6 city3)
         (= (timeTerre city3 city6) 23)
         (route city3 city6)
         (= (timeTerre city3 city1) 4)
         (route city3 city1)
         (= (timeTerre city3 city2) 18)
         (route city3 city2)
         (= (timeTerre city3 city4) 12)
         (route city3 city4)
         (= (timeTerre city3 city5) 9)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 15)
         (route city0 city4)
         (= (timeTerre city4 city0) 15)
         (route city4 city0)
         (= (timeTerre city6 city4) 15)
         (route city6 city4)
         (= (timeTerre city4 city6) 15)
         (route city4 city6)
         (= (timeTerre city4 city1) 16)
         (route city4 city1)
         (= (timeTerre city4 city2) 7)
         (route city4 city2)
         (= (timeTerre city4 city3) 12)
         (route city4 city3)
         (= (timeTerre city4 city5) 6)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 16)
         (route city0 city5)
         (= (timeTerre city5 city0) 16)
         (route city5 city0)
         (= (timeTerre city6 city5) 14)
         (route city6 city5)
         (= (timeTerre city5 city6) 14)
         (route city5 city6)
         (= (timeTerre city5 city1) 13)
         (route city5 city1)
         (= (timeTerre city5 city2) 13)
         (route city5 city2)
         (= (timeTerre city5 city3) 9)
         (route city5 city3)
         (= (timeTerre city5 city4) 6)
         (route city5 city4)
         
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
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at person7 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         (at plane4 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 10 17 11 15 16 
; Durations (C_G side) : 
; 27 19 23 15 14 
; Costs : 
; 4 4 4 6 5 
; Central flights : 
; 0 21 4 16 13 
; 21 0 18 7 13 
; 4 18 0 12 9 
; 16 7 12 0 6 
; 13 13 9 6 0 