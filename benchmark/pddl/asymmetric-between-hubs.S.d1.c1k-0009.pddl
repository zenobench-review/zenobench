(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 person7 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 60)
         (= (citythreat city2) 383)
         (= (citythreat city3) 751)
         (= (citythreat city4) 843)
         (= (citythreat city5) 79)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 20)
         (route city0 city1)
         (= (timeTerre city1 city0) 20)
         (route city1 city0)
         (= (timeTerre city6 city1) 10)
         (route city6 city1)
         (= (timeTerre city1 city6) 10)
         (route city1 city6)
         (= (timeTerre city1 city2) 10)
         (route city1 city2)
         (= (timeTerre city1 city3) 6)
         (route city1 city3)
         (= (timeTerre city1 city4) 13)
         (route city1 city4)
         (= (timeTerre city1 city5) 10)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 15)
         (route city0 city2)
         (= (timeTerre city2 city0) 15)
         (route city2 city0)
         (= (timeTerre city6 city2) 20)
         (route city6 city2)
         (= (timeTerre city2 city6) 20)
         (route city2 city6)
         (= (timeTerre city2 city1) 10)
         (route city2 city1)
         (= (timeTerre city2 city3) 6)
         (route city2 city3)
         (= (timeTerre city2 city4) 21)
         (route city2 city4)
         (= (timeTerre city2 city5) 18)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 20)
         (route city0 city3)
         (= (timeTerre city3 city0) 20)
         (route city3 city0)
         (= (timeTerre city6 city3) 15)
         (route city6 city3)
         (= (timeTerre city3 city6) 15)
         (route city3 city6)
         (= (timeTerre city3 city1) 6)
         (route city3 city1)
         (= (timeTerre city3 city2) 6)
         (route city3 city2)
         (= (timeTerre city3 city4) 19)
         (route city3 city4)
         (= (timeTerre city3 city5) 16)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 22)
         (route city0 city4)
         (= (timeTerre city4 city0) 22)
         (route city4 city0)
         (= (timeTerre city6 city4) 14)
         (route city6 city4)
         (= (timeTerre city4 city6) 14)
         (route city4 city6)
         (= (timeTerre city4 city1) 13)
         (route city4 city1)
         (= (timeTerre city4 city2) 21)
         (route city4 city2)
         (= (timeTerre city4 city3) 19)
         (route city4 city3)
         (= (timeTerre city4 city5) 3)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 22)
         (route city0 city5)
         (= (timeTerre city5 city0) 22)
         (route city5 city0)
         (= (timeTerre city6 city5) 11)
         (route city6 city5)
         (= (timeTerre city5 city6) 11)
         (route city5 city6)
         (= (timeTerre city5 city1) 10)
         (route city5 city1)
         (= (timeTerre city5 city2) 18)
         (route city5 city2)
         (= (timeTerre city5 city3) 16)
         (route city5 city3)
         (= (timeTerre city5 city4) 3)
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
; 20 15 20 22 22 
; Durations (C_G side) : 
; 10 20 15 14 11 
; Costs : 
; 60 383 751 843 79 
; Central flights : 
; 0 10 6 13 10 
; 10 0 6 21 18 
; 6 6 0 19 16 
; 13 21 19 0 3 
; 10 18 16 3 0 