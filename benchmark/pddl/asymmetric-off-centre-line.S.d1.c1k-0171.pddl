(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 398)
         (= (citythreat city2) 190)
         (= (citythreat city3) 681)
         (= (citythreat city4) 753)
         (= (citythreat city5) 663)
         (= (citythreat city6) 607)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 10)
         (route city0 city1)
         (= (timeTerre city1 city0) 10)
         (route city1 city0)
         (= (timeTerre city7 city1) 20)
         (route city7 city1)
         (= (timeTerre city1 city7) 20)
         (route city1 city7)
         (= (timeTerre city1 city2) 14)
         (route city1 city2)
         (= (timeTerre city1 city3) 23)
         (route city1 city3)
         (= (timeTerre city1 city4) 1)
         (route city1 city4)
         (= (timeTerre city1 city5) 7)
         (route city1 city5)
         (= (timeTerre city1 city6) 27)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 17)
         (route city0 city2)
         (= (timeTerre city2 city0) 17)
         (route city2 city0)
         (= (timeTerre city7 city2) 24)
         (route city7 city2)
         (= (timeTerre city2 city7) 24)
         (route city2 city7)
         (= (timeTerre city2 city1) 14)
         (route city2 city1)
         (= (timeTerre city2 city3) 9)
         (route city2 city3)
         (= (timeTerre city2 city4) 13)
         (route city2 city4)
         (= (timeTerre city2 city5) 7)
         (route city2 city5)
         (= (timeTerre city2 city6) 13)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 25)
         (route city0 city3)
         (= (timeTerre city3 city0) 25)
         (route city3 city0)
         (= (timeTerre city7 city3) 30)
         (route city7 city3)
         (= (timeTerre city3 city7) 30)
         (route city3 city7)
         (= (timeTerre city3 city1) 23)
         (route city3 city1)
         (= (timeTerre city3 city2) 9)
         (route city3 city2)
         (= (timeTerre city3 city4) 22)
         (route city3 city4)
         (= (timeTerre city3 city5) 16)
         (route city3 city5)
         (= (timeTerre city3 city6) 4)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 10)
         (route city0 city4)
         (= (timeTerre city4 city0) 10)
         (route city4 city0)
         (= (timeTerre city7 city4) 20)
         (route city7 city4)
         (= (timeTerre city4 city7) 20)
         (route city4 city7)
         (= (timeTerre city4 city1) 1)
         (route city4 city1)
         (= (timeTerre city4 city2) 13)
         (route city4 city2)
         (= (timeTerre city4 city3) 22)
         (route city4 city3)
         (= (timeTerre city4 city5) 6)
         (route city4 city5)
         (= (timeTerre city4 city6) 26)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 12)
         (route city0 city5)
         (= (timeTerre city5 city0) 12)
         (route city5 city0)
         (= (timeTerre city7 city5) 21)
         (route city7 city5)
         (= (timeTerre city5 city7) 21)
         (route city5 city7)
         (= (timeTerre city5 city1) 7)
         (route city5 city1)
         (= (timeTerre city5 city2) 7)
         (route city5 city2)
         (= (timeTerre city5 city3) 16)
         (route city5 city3)
         (= (timeTerre city5 city4) 6)
         (route city5 city4)
         (= (timeTerre city5 city6) 20)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 29)
         (route city0 city6)
         (= (timeTerre city6 city0) 29)
         (route city6 city0)
         (= (timeTerre city7 city6) 34)
         (route city7 city6)
         (= (timeTerre city6 city7) 34)
         (route city6 city7)
         (= (timeTerre city6 city1) 27)
         (route city6 city1)
         (= (timeTerre city6 city2) 13)
         (route city6 city2)
         (= (timeTerre city6 city3) 4)
         (route city6 city3)
         (= (timeTerre city6 city4) 26)
         (route city6 city4)
         (= (timeTerre city6 city5) 20)
         (route city6 city5)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city7)
         (at person2 city7)
         (at person3 city7)
         (at plane1 city7)
         (at plane2 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 10 17 25 10 12 29 
; Durations (C_G side) : 
; 20 24 30 20 21 34 
; Costs : 
; 398 190 681 753 663 607 
; Central flights : 
; 0 14 23 1 7 27 
; 14 0 9 13 7 13 
; 23 9 0 22 16 4 
; 1 13 22 0 6 26 
; 7 7 16 6 0 20 
; 27 13 4 26 20 0 