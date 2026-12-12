(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 993)
         (= (citythreat city2) 348)
         (= (citythreat city3) 602)
         (= (citythreat city4) 549)
         (= (citythreat city5) 562)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 31)
         (route city0 city1)
         (= (timeTerre city1 city0) 31)
         (route city1 city0)
         (= (timeTerre city6 city1) 35)
         (route city6 city1)
         (= (timeTerre city1 city6) 35)
         (route city1 city6)
         (= (timeTerre city1 city2) 19)
         (route city1 city2)
         (= (timeTerre city1 city3) 3)
         (route city1 city3)
         (= (timeTerre city1 city4) 24)
         (route city1 city4)
         (= (timeTerre city1 city5) 12)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 14)
         (route city0 city2)
         (= (timeTerre city2 city0) 14)
         (route city2 city0)
         (= (timeTerre city6 city2) 22)
         (route city6 city2)
         (= (timeTerre city2 city6) 22)
         (route city2 city6)
         (= (timeTerre city2 city1) 19)
         (route city2 city1)
         (= (timeTerre city2 city3) 16)
         (route city2 city3)
         (= (timeTerre city2 city4) 5)
         (route city2 city4)
         (= (timeTerre city2 city5) 7)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 28)
         (route city0 city3)
         (= (timeTerre city3 city0) 28)
         (route city3 city0)
         (= (timeTerre city6 city3) 33)
         (route city6 city3)
         (= (timeTerre city3 city6) 33)
         (route city3 city6)
         (= (timeTerre city3 city1) 3)
         (route city3 city1)
         (= (timeTerre city3 city2) 16)
         (route city3 city2)
         (= (timeTerre city3 city4) 21)
         (route city3 city4)
         (= (timeTerre city3 city5) 9)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 11)
         (route city0 city4)
         (= (timeTerre city4 city0) 11)
         (route city4 city0)
         (= (timeTerre city6 city4) 21)
         (route city6 city4)
         (= (timeTerre city4 city6) 21)
         (route city4 city6)
         (= (timeTerre city4 city1) 24)
         (route city4 city1)
         (= (timeTerre city4 city2) 5)
         (route city4 city2)
         (= (timeTerre city4 city3) 21)
         (route city4 city3)
         (= (timeTerre city4 city5) 12)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 20)
         (route city0 city5)
         (= (timeTerre city5 city0) 20)
         (route city5 city0)
         (= (timeTerre city6 city5) 26)
         (route city6 city5)
         (= (timeTerre city5 city6) 26)
         (route city5 city6)
         (= (timeTerre city5 city1) 12)
         (route city5 city1)
         (= (timeTerre city5 city2) 7)
         (route city5 city2)
         (= (timeTerre city5 city3) 9)
         (route city5 city3)
         (= (timeTerre city5 city4) 12)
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
         (at person8 city0)
         (at person9 city0)
         (at person10 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at person7 city6)
         (at person8 city6)
         (at person9 city6)
         (at person10 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         (at plane4 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 31 14 28 11 20 
; Durations (C_G side) : 
; 35 22 33 21 26 
; Costs : 
; 993 348 602 549 562 
; Central flights : 
; 0 19 3 24 12 
; 19 0 16 5 7 
; 3 16 0 21 9 
; 24 5 21 0 12 
; 12 7 9 12 0 